"""
Carga de DataFrames a la base [BigQuery] de SQL Server (10.112.42.4) por la API de TI.

Flujo de la API (reemplazo atomico de la tabla completa, equivalente a WRITE_TRUNCATE):
    POST /api/datos/<tabla>/carga                 -> abre carga (tabla temporal)
    POST /api/datos/<tabla>/carga/<id>/lote       -> {"filas": [...]}  max 10,000 filas
    POST /api/datos/<tabla>/carga/<id>/confirmar  -> {"total_filas": N} intercambia (ALTER TABLE SWITCH)
    POST /api/datos/<tabla>/carga/<id>/cancelar   -> descarta la temporal; la tabla definitiva no cambia
Mientras no se confirma, quien lee la tabla sigue viendo la version anterior completa.

Configuracion por variables de entorno:
    CAPTA_API_KEY   llave de escritura (secreto de GitHub). Obligatoria: sin ella el script falla.
    CAPTA_API_URL   opcional, por defecto https://api.apps-captasoluciones.com

Uso:
    from sql_api_io import cargar_dataframe
    cargar_dataframe(df, "CanjeMesActual")

    # Archivos grandes leidos por partes:
    from sql_api_io import CargaSQL
    with CargaSQL("Full") as carga:          # si hay excepcion, cancela solo
        for chunk in pd.read_csv(..., chunksize=100_000):
            carga.enviar(chunk)
    # al salir del with sin error, confirma
"""
import json
import os
import random
import re
import sys
import time
from concurrent.futures import ThreadPoolExecutor

import pandas as pd
import requests

API_URL = os.environ.get("CAPTA_API_URL", "https://api.apps-captasoluciones.com").rstrip("/")
# Cloudflare bloquea el User-Agent por defecto de Python (error 1010)
USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) etl-cliente/1.0"

FILAS_POR_LOTE = 5_000   # probado estable; 10,000 x 8 genera 502 de Cloudflare
# La API permite 8 peticiones de carga a la vez POR LLAVE (no por tabla). Varios workflows
# corren al mismo tiempo, asi que cada script usa 3 y los 429 se esperan con paciencia.
PARALELO = 3
ESPERA_MAX_429 = 20 * 60  # s maximos esperando lugar libre (429) por cada peticion
BLOQUE_CONVERSION = 100_000
REINTENTOS = 5
ESPERA_CARGA_ABIERTA = 20 * 60  # s que se espera si otra corrida tiene la carga abierta

# Nombre de la tabla en SQL -> nombre en la API (estos 4 ya existian en otra base)
ALIAS_API = {
    "CobranzaEstimada": "bq_CobranzaEstimada",
    "DetalladoDeCanje": "bq_DetalladoDeCanje",
    "EvaluacionFinancieraBitacora": "bq_EvaluacionFinancieraBitacora",
    "Rentabilidad": "bq_Rentabilidad",
}

_DDL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sql", "Crear_Tablas_BigQuery_DB.sql")
_esquema_cache = None


def _log(msg):
    print(f"[SQL] {msg}", flush=True)


def esquema():
    """{tabla: {columna: (tipo, largo)}} leido del DDL del repo (fuente unica de tipos)."""
    global _esquema_cache
    if _esquema_cache is None:
        texto = open(_DDL, encoding="utf-8-sig").read()
        res = {}
        for m in re.finditer(r"CREATE TABLE dbo\.\[(\w+)\]\s*\((.*?)\n\);", texto, re.S):
            cols = {}
            for c in re.finditer(r"^\s*\[(\w+)\]\s+(NVARCHAR|INT|FLOAT|DECIMAL|DATETIME2)(?:\((\w+)(?:,\s*\d+)?\))?",
                                 m.group(2), re.M):
                nombre, tipo, largo = c.group(1), c.group(2), c.group(3)
                if nombre == "FechaCarga":
                    continue  # la llena el DEFAULT del servidor
                largo = None if largo in (None, "MAX") or tipo != "NVARCHAR" else int(largo)
                cols[nombre] = (tipo, largo)
            res[m.group(1)] = cols
        _esquema_cache = res
    return _esquema_cache


# ----------------------------------------------------------------------------
# Conversion de tipos al DDL de SQL Server
# ----------------------------------------------------------------------------
def _es_nulo(v):
    return v is None or v is pd.NA or v is pd.NaT or (isinstance(v, float) and v != v)


def _a_texto(s, largo):
    def conv(v):
        if _es_nulo(v):
            return None
        if isinstance(v, float) and v.is_integer():
            v = int(v)                      # 123.0 -> "123" (pandas lee enteros con nulos como float)
        elif isinstance(v, pd.Timestamp):
            v = v.isoformat()
        return str(v)
    out = _sin_nulos([conv(v) for v in s.tolist()], s.index)
    if largo:
        largos = out.map(lambda v: len(v) if v is not None else 0)
        n = int((largos > largo).sum())
        if n:
            _log(f"  aviso: {s.name}: {n} valores mas largos que NVARCHAR({largo}); se recortan")
            out = out.map(lambda v: v[:largo] if v is not None else None)
    return out


def _sin_nulos(valores, index):
    """Serie object con None en lugar de NaN/NaT/NA (JSON no admite NaN)."""
    return pd.Series([None if _es_nulo(v) else v for v in valores],
                     index=index, dtype=object)


def _a_entero(s):
    num = pd.to_numeric(s, errors="coerce")
    fuera = num.notna() & ((num != num.round()) | (num.abs() > 2_147_483_647))
    if fuera.any():
        _log(f"  aviso: {s.name}: {int(fuera.sum())} valores no caben en INT; se envian como NULL")
        num = num.mask(fuera)
    return _sin_nulos([None if _es_nulo(v) else int(v) for v in num.tolist()], s.index)


def _a_decimal(s):
    num = pd.to_numeric(s, errors="coerce").replace([float("inf"), float("-inf")], float("nan"))
    return _sin_nulos(num.tolist(), s.index)


def _a_fecha(s):
    f = pd.to_datetime(s, errors="coerce")
    try:
        f = f.dt.tz_localize(None)
    except (TypeError, AttributeError):
        f = f.dt.tz_convert(None)
    return _sin_nulos(f.dt.strftime("%Y-%m-%dT%H:%M:%S.%f").str[:23].tolist(), s.index)


def preparar(df, tabla):
    """Deja el DataFrame con las columnas y tipos de la tabla SQL (nulos como None)."""
    cols = esquema()[tabla]
    sobran = [c for c in df.columns if c not in cols]
    if sobran:
        _log(f"  aviso: columnas que no existen en dbo.{tabla} y se omiten: {sobran}")
    out = {}
    for c in df.columns:
        if c not in cols:
            continue
        tipo, largo = cols[c]
        if tipo == "NVARCHAR":
            out[c] = _a_texto(df[c], largo)
        elif tipo == "INT":
            out[c] = _a_entero(df[c])
        elif tipo in ("FLOAT", "DECIMAL"):
            out[c] = _a_decimal(df[c])
        else:
            out[c] = _a_fecha(df[c])
    return pd.DataFrame(out, index=df.index)


# ----------------------------------------------------------------------------
# Cliente de la API
# ----------------------------------------------------------------------------
class ErrorCargaSQL(RuntimeError):
    pass


class CargaSQL:
    def __init__(self, tabla, key=None, tolerante=False):
        """tolerante=True: un error al abrir o enviar no interrumpe al script; la carga se
        cancela y el error se lanza hasta confirmar()."""
        if tabla not in esquema():
            raise ErrorCargaSQL(f"La tabla {tabla} no esta en sql/Crear_Tablas_BigQuery_DB.sql")
        self.tabla = tabla
        self.tabla_api = ALIAS_API.get(tabla, tabla)
        # strip(): al pegar el secreto en GitHub suele quedar un salto de linea al final
        self.key = (key or os.environ.get("CAPTA_API_KEY") or "").strip()
        if not self.key:
            raise ErrorCargaSQL("Falta CAPTA_API_KEY (secreto de GitHub con la llave de escritura de la API)")
        self.activa = True
        self.id_carga = None
        self.total = 0
        self.t0 = None
        self._s = requests.Session()
        self._s.mount("https://", requests.adapters.HTTPAdapter(pool_connections=PARALELO, pool_maxsize=PARALELO * 2))
        self._s.headers.update({"x-api-key": self.key or "", "User-Agent": USER_AGENT, "Accept": "application/json"})
        self._pool = None
        self.tolerante = tolerante
        self.error = None

    def _fallo(self, e):
        if not self.tolerante:
            raise e
        self.error = e
        _log(f"ERROR en la carga de dbo.{self.tabla}: {e} (se sigue con el resto del script)")
        self.cancelar()
        self.activa = False

    # --- HTTP con reintentos (red, 429 y 5xx) ---
    def _post(self, ruta, cuerpo, timeout=120):
        url = f"{API_URL}/api/datos/{self.tabla_api}{ruta}"
        datos = json.dumps(cuerpo, ensure_ascii=False, allow_nan=False).encode("utf-8")
        ultimo = None
        intento = 0          # fallos de red / 5xx
        limite_429 = time.time() + ESPERA_MAX_429
        avisos_429 = 0
        while True:
            try:
                r = self._s.post(url, data=datos, headers={"Content-Type": "application/json"}, timeout=timeout)
                if r.status_code == 429:
                    # Otra corrida ocupa los lugares de la llave: esperar sin gastar reintentos
                    if time.time() > limite_429:
                        raise ErrorCargaSQL(f"{ruta or '/'}: la API siguio ocupada (429) {ESPERA_MAX_429 // 60} min")
                    if avisos_429 % 20 == 0:
                        _log("  API ocupada por otras cargas (429); esperando lugar...")
                    avisos_429 += 1
                    time.sleep(random.uniform(3, 10))
                    continue
                if r.status_code < 500:
                    return r
                ultimo = f"HTTP {r.status_code}: {r.text[:200]}"
            except requests.exceptions.InvalidHeader:
                # No reintentar ni mostrar el detalle: el mensaje de requests incluye la llave
                raise ErrorCargaSQL("CAPTA_API_KEY tiene caracteres invalidos (espacios o saltos de linea)")
            except requests.RequestException as e:
                ultimo = self._ocultar(f"{type(e).__name__}: {e}")
            intento += 1
            if intento >= REINTENTOS:
                raise ErrorCargaSQL(f"{ruta or '/'} fallo tras {REINTENTOS} intentos: {ultimo}")
            espera = min(60, 3 * 2 ** intento)
            _log(f"  reintento {intento}/{REINTENTOS - 1} en {espera}s ({ultimo[:120]})")
            time.sleep(espera)

    def _ocultar(self, texto):
        """Nunca dejar la llave (ni un pedazo) en los logs: el repo es publico."""
        if self.key:
            texto = texto.replace(self.key, "***")
            # tambien pedazos (un error recortado puede mostrar solo el inicio de la llave)
            texto = re.sub(r"[0-9a-fA-F-]{6,}", lambda m: "***" if m.group(0) in self.key else m.group(0), texto)
        return texto

    def abrir(self):
        try:
            return self._abrir()
        except Exception as e:
            self._fallo(e)
            return self

    def _abrir(self):
        self.t0 = time.time()
        limite = time.time() + ESPERA_CARGA_ABIERTA
        while True:
            r = self._post("/carga", {})
            if r.status_code == 201:
                self.id_carga = r.json()["id_carga"]
                break
            if r.status_code == 409 and "id_carga" in r.text:
                previa = r.json().get("id_carga")
                if time.time() < limite:
                    _log(f"  otra carga de {self.tabla_api} sigue abierta ({previa}); espero 60s")
                    time.sleep(60)
                    continue
                _log(f"  la carga {previa} lleva mas de {ESPERA_CARGA_ABIERTA // 60} min abierta; se cancela por vieja")
                self._post(f"/carga/{previa}/cancelar", {})
                continue
            raise ErrorCargaSQL(f"No se pudo abrir la carga de {self.tabla_api}: HTTP {r.status_code} {r.text[:300]}")
        self._pool = ThreadPoolExecutor(PARALELO)
        _log(f"Carga abierta en dbo.{self.tabla} ({self.id_carga})")
        return self

    def _lote(self, filas):
        r = self._post(f"/carga/{self.id_carga}/lote", {"filas": filas}, timeout=300)
        if r.status_code != 201:
            raise ErrorCargaSQL(f"Lote rechazado en {self.tabla_api}: HTTP {r.status_code} {r.text[:300]}")
        return len(filas)

    def enviar(self, df):
        """Convierte y envia un DataFrame (o una parte) a la carga abierta."""
        if not self.activa or df is None or len(df) == 0:
            return
        try:
            self._enviar(df)
        except Exception as e:
            self._fallo(e)

    def _enviar(self, df):
        if self.id_carga is None:
            self.abrir()
        # por bloques para no duplicar en memoria tablas de millones de filas
        for inicio in range(0, len(df), BLOQUE_CONVERSION):
            registros = preparar(df.iloc[inicio:inicio + BLOQUE_CONVERSION], self.tabla).to_dict("records")
            lotes = [registros[i:i + FILAS_POR_LOTE] for i in range(0, len(registros), FILAS_POR_LOTE)]
            for n in self._pool.map(self._lote, lotes):
                self.total += n
            _log(f"  {self.total:,} filas enviadas a dbo.{self.tabla}")

    def confirmar(self):
        if self.error is not None:
            raise ErrorCargaSQL(f"La carga de dbo.{self.tabla} fallo y no se confirmo: {self.error}")
        if not self.activa or self.id_carga is None:
            return
        r = self._post(f"/carga/{self.id_carga}/confirmar", {"total_filas": self.total}, timeout=600)
        if r.status_code not in (200, 201):
            raise ErrorCargaSQL(f"Confirmar fallo en {self.tabla_api}: HTTP {r.status_code} {r.text[:300]}")
        _log(f"dbo.{self.tabla} reemplazada: {self.total:,} filas en {time.time() - self.t0:,.0f}s")
        self.id_carga = None

    def cancelar(self):
        if self.activa and self.id_carga:
            try:
                self._post(f"/carga/{self.id_carga}/cancelar", {})
                _log(f"Carga de dbo.{self.tabla} cancelada; la tabla anterior queda intacta")
            except Exception as e:
                _log(f"  no se pudo cancelar la carga {self.id_carga}: {e}")
            self.id_carga = None

    def __enter__(self):
        return self.abrir()

    def __exit__(self, tipo, exc, tb):
        try:
            if tipo is None:
                self.confirmar()
            else:
                self.cancelar()
        finally:
            if self._pool:
                self._pool.shutdown(wait=False)
        return False


def cargar_dataframe(df, tabla, salir_si_falla=True):
    """Reemplaza dbo.<tabla> con el DataFrame. Si falla, la tabla anterior queda intacta."""
    try:
        with CargaSQL(tabla) as carga:
            carga.enviar(df)
        return True
    except Exception as e:
        _log(f"ERROR cargando dbo.{tabla}: {e}")
        if salir_si_falla:
            sys.exit(1)
        return False

import pandas as pd
from googleapiclient.discovery import build
from googleapiclient.http import MediaIoBaseDownload
from google.oauth2 import service_account
import os

# -----------------------------
# Configuración de credenciales (MULTI-ENTORNO)
# Se usan solo para descargar el CSV de Google Drive.
# -----------------------------
def configurar_credenciales():
    github_creds = os.path.expanduser("~/gcp_credentials.json")
    if os.path.exists(github_creds):
        os.environ["GOOGLE_APPLICATION_CREDENTIALS"] = github_creds
        print("✅ Usando credenciales de GitHub Actions")
        return
    local_creds = r"C:\PyScripts\lookerstudio-consolidacion-c10dd284ce9d.json"
    if os.path.exists(local_creds):
        os.environ["GOOGLE_APPLICATION_CREDENTIALS"] = local_creds
        print("✅ Usando credenciales locales")
        return
    print("❌ No se encontraron credenciales de Google")
    raise EnvironmentError("No se pudo configurar la autenticación con Google Drive")

configurar_credenciales()

# -----------------------------
# Configuración de parámetros
# -----------------------------
file_id = "1TP2sdPjpy5jdP8xmdwmIv9HbCkKz92gn"
archivo_csv = "ComportamientodeLineadeCredito.csv"
tabla_sql = "ComportamientodeLineadeCredito"

# Columnas de la tabla, en el orden que tenía la consulta original
COLUMNAS = [
    "Codigo", "NombreCompleto", "Limite", "LineaCredito", "CapacidadPago",
    "LimiteCreditoPersonal", "FactorLiberacionDisponible", "MontoLimiteExtendido",
    "Proyectado", "Comentario", "EstatusEnlace", "TipoBaja", "UsuarioModifico",
    "FechaModificacion", "FechaExpiracion", "FechaEvaluacion", "FechaAlta",
    "ExtenderLimite", "Sucursal", "SinAval", "Nivel", "Coordinador",
    "SaldoCapitalActual", "SaldoCapital", "SaldoaLiberar", "SaldoProximomesLiberar",
    "DiasVencimiento", "TempDisponible", "CanjeActual1", "MontoEnTransito",
    "CanjeEnTransito", "TipodeLiberacion1", "CapitalAnticipado1", "CapitalAnticipado",
    "TipodeLiberacion", "CanjeActual", "DisponibleTotal", "Disponible",
    "EstatusLinea", "Sugerencia",
]
# Vienen con formato "$ 1,000": se deja solo el número
COLUMNAS_MONEDA = [
    "Limite", "LineaCredito", "CapacidadPago", "LimiteCreditoPersonal",
    "FactorLiberacionDisponible", "MontoLimiteExtendido", "Proyectado",
]

# -----------------------------
# 1. Descargar CSV de Drive
# -----------------------------
def descargar_drive(file_id, destino):
    print("📥 Descargando CSV con API de Drive...")
    try:
        creds = service_account.Credentials.from_service_account_file(
            os.environ["GOOGLE_APPLICATION_CREDENTIALS"],
            scopes=["https://www.googleapis.com/auth/drive.readonly"]
        )
        service = build("drive", "v3", credentials=creds)
        request = service.files().get_media(fileId=file_id)
        with open(destino, "wb") as f:
            downloader = MediaIoBaseDownload(f, request)
            done = False
            while not done:
                status, done = downloader.next_chunk()
        print(f"✅ Archivo descargado: {destino}")
    except Exception as e:
        print(f"❌ Error al descargar el archivo: {e}")
        exit(1)

descargar_drive(file_id, archivo_csv)

# -----------------------------
# 2. Leer CSV y limpiar
# -----------------------------
print("📖 Leyendo CSV...")
try:
    df = pd.read_csv(archivo_csv, sep=",", on_bad_lines="skip", low_memory=False, encoding="utf-8-sig")
except Exception as e:
    print(f"❌ Error al leer el CSV: {e}")
    exit(1)
df.columns = (
    df.columns
    .str.strip()
    .str.replace(" ", "_")
    .str.replace(r"[^a-zA-Z0-9_]", "", regex=True)
)
faltan = [c for c in COLUMNAS if c not in df.columns]
if faltan:
    print(f"❌ El CSV no trae las columnas: {faltan}")
    exit(1)
df = df[COLUMNAS].copy()
for col in COLUMNAS_MONEDA:
    df[col] = pd.to_numeric(
        df[col].astype(str).str.replace(r"[^0-9.]", "", regex=True).replace("", None),
        errors="coerce",
    )
print(f"✅ CSV leído y limpio. Filas: {len(df)} | Columnas: {len(df.columns)}")

# -----------------------------
# 3. Subir a SQL Server (base [BigQuery] en 10.112.42.4, API de TI)
# -----------------------------
from sql_api_io import cargar_dataframe
cargar_dataframe(df, tabla_sql)

print("🎉 Proceso completado exitosamente")

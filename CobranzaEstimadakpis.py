import pandas as pd
from descarga_drive import descargar
import os
# -----------------------------
# Configuración de credenciales (MULTI-ENTORNO)
# -----------------------------
def configurar_credenciales():
    """Detecta el entorno y configura las credenciales apropiadas"""

    # 1. GitHub Actions (busca credenciales en el home del usuario)
    github_creds = os.path.expanduser("~/gcp_credentials.json")
    if os.path.exists(github_creds):
        os.environ["GOOGLE_APPLICATION_CREDENTIALS"] = github_creds
        print("✅ Usando credenciales de GitHub Actions")
        return

    # 2. PC Local (Windows)
    local_creds = r"C:\PyScripts\lookerstudio-consolidacion-c10dd284ce9d.json"
    if os.path.exists(local_creds):
        os.environ["GOOGLE_APPLICATION_CREDENTIALS"] = local_creds
        print("✅ Usando credenciales locales")
        return

    # 3. Google Colab (usa autenticación nativa)
    try:
        from google.colab import auth
        auth.authenticate_user()
        print("✅ Usando autenticación de Google Colab")
        return
    except ImportError:
        pass

    # Si no encontró ninguna credencial
    print("❌ No se encontraron credenciales de GCP")
    raise EnvironmentError("No se pudo configurar la autenticación con Google Cloud")
# Configurar credenciales según el entorno
configurar_credenciales()
# -----------------------------
# Configuración de parámetros
# -----------------------------

file_id = "1SKZzyVE3PdoS_e1clegA9sGb5vdRX3aY"
archivo_csv = "Kpi_Estimada.csv"
tabla_sql = "CobranzaEstimadakpis"
# -----------------------------
# 1. Descargar CSV
# -----------------------------
print("📥 Descargando CSV...")
try:
    descargar(file_id, archivo_csv)
    print(f"✅ Archivo descargado: {archivo_csv}")
except Exception as e:
    print(f"❌ Error al descargar el archivo: {e}")
    exit(1)
# -----------------------------
# 2. Leer CSV
# -----------------------------
print("📖 Leyendo CSV...")
try:
    df = pd.read_csv(archivo_csv, sep=",", on_bad_lines='skip', low_memory=False, encoding='utf-8-sig')
    print(f"✅ CSV leído correctamente. Filas: {len(df)} | Columnas: {len(df.columns)}")
except Exception as e:
    print(f"❌ Error al leer el CSV: {e}")
    exit(1)
# -----------------------------
# 3. Limpiar nombres de columnas
# -----------------------------
df.columns = (
    df.columns
    .str.strip()
    .str.replace(" ", "_")
    .str.replace(r"[^a-zA-Z0-9_]", "", regex=True)
)
print("🧹 Nombres de columnas limpiados")
# -----------------------------
# 4. Subir a SQL Server (base [BigQuery] en 10.112.42.4, API de TI)
# -----------------------------
from sql_api_io import cargar_dataframe
cargar_dataframe(df, tabla_sql)
print("🎉 Proceso completado exitosamente")

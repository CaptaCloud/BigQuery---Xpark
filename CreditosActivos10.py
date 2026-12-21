import pandas as pd
from googleapiclient.discovery import build
from googleapiclient.http import MediaIoBaseDownload
from google.oauth2 import service_account
import os

# -----------------------------
# Configuración de credenciales (MULTI-ENTORNO)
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
    try:
        from google.colab import auth
        auth.authenticate_user()
        print("✅ Usando autenticación de Google Colab")
        return
    except ImportError:
        pass
    print("❌ No se encontraron credenciales de GCP")
    raise EnvironmentError("No se pudo configurar la autenticación con Google Cloud")

configurar_credenciales()

# -----------------------------
# Configuración de parámetros
# -----------------------------
file_id = "1Tu1__f_w-s7V2UCyP5RFVNRMFtnJ0zfE"
archivo_csv = "CreditosActivos10_descargado.csv"
tabla_sql = "Full"

# -----------------------------
# 1. Descargar CSV con API de Drive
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
                print(f"  ⬇️ Descargando... {int(status.progress() * 100)}%")
        print(f"✅ Archivo descargado: {destino}")
    except Exception as e:
        print(f"❌ Error al descargar el archivo: {e}")
        exit(1)

descargar_drive(file_id, archivo_csv)

# -----------------------------
# 2. Limpiar nombres de columnas
# -----------------------------
def limpiar_chunk(chunk):
    chunk.columns = (
        chunk.columns
        .str.strip()
        .str.replace(" ", "_")
        .str.replace(r"[^a-zA-Z0-9_]", "", regex=True)
    )
    for col in chunk.select_dtypes(include='object').columns:
        chunk[col] = chunk[col].str.strip()
    return chunk

# -----------------------------
# 3. Leer CSV por partes y subir a SQL Server
# -----------------------------
print("📖 Leyendo CSV por partes y subiendo a SQL Server...")
from sql_api_io import CargaSQL
CHUNK_SIZE = 100_000
total_filas = 0
i = 0

try:
    # Reemplazo atomico: la tabla anterior se mantiene hasta confirmar al salir del with;
    # si algo falla, la carga se cancela y la tabla anterior queda intacta.
    with CargaSQL(tabla_sql) as carga_sql:
        chunks = pd.read_csv(
            archivo_csv,
            sep=",",
            on_bad_lines='skip',
            low_memory=False,
            encoding='utf-8-sig',
            chunksize=CHUNK_SIZE
        )
        for i, chunk in enumerate(chunks):
            chunk = limpiar_chunk(chunk)
            carga_sql.enviar(chunk)
            total_filas += len(chunk)
            print(f"✅ Parte {i+1} enviada | Filas acumuladas: {total_filas:,}")

    print(f"🎉 Total filas cargadas en SQL Server: {total_filas:,}")

except Exception as e:
    print(f"❌ Error cargando a SQL Server (parte {i+1}): {e}")
    exit(1)

"""
Descarga de archivos de Google Drive con la cuenta de servicio (GOOGLE_APPLICATION_CREDENTIALS).

Reemplaza a gdown: gdown depende de que el archivo este compartido "Cualquiera con el enlace"
y Drive lo bloquea tras muchos accesos (asi fallaba CanjeMesActual desde el 18-dic-2026).
La cuenta de servicio solo necesita permiso de lectura sobre el archivo.
"""
import os
import time

from google.oauth2 import service_account
from googleapiclient.discovery import build
from googleapiclient.http import MediaIoBaseDownload

_TAMANO_PARTE = 100 * 1024 * 1024  # 100 MB por peticion (DetalladodeCanje.csv pesa ~4.7 GB)


def descargar(file_id, destino, intentos=3):
    creds = service_account.Credentials.from_service_account_file(
        os.environ["GOOGLE_APPLICATION_CREDENTIALS"],
        scopes=["https://www.googleapis.com/auth/drive.readonly"],
    )
    service = build("drive", "v3", credentials=creds, cache_discovery=False)
    for intento in range(1, intentos + 1):
        try:
            request = service.files().get_media(fileId=file_id, supportsAllDrives=True)
            with open(destino, "wb") as f:
                downloader = MediaIoBaseDownload(f, request, chunksize=_TAMANO_PARTE)
                done = False
                while not done:
                    status, done = downloader.next_chunk(num_retries=5)
                    if status:
                        print(f"  ⬇️ {destino}: {int(status.progress() * 100)}%", flush=True)
            if os.path.getsize(destino) == 0:
                raise IOError("archivo vacio")
            return destino
        except Exception as e:
            if intento == intentos:
                raise
            print(f"  ⚠️ Descarga de {destino} fallo ({e}); reintento {intento}/{intentos - 1}", flush=True)
            time.sleep(10 * intento)

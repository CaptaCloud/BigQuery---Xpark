# BigQuery---Xpark

Cargas de los CSV de Google Drive a SQL Server (base `[BigQuery]` en 10.112.42.4) por la API de TI.
**No escribe ni lee nada en Google BigQuery**: las credenciales de Google solo se usan para descargar los CSV de Drive.

- `sql_api_io.py`: reemplazo atómico de cada tabla (`/carga` → lotes de 5,000 → `/confirmar`); si algo falla se cancela y la tabla anterior queda intacta. Tipos tomados de `sql/Crear_Tablas_BigQuery_DB.sql`.
- Secretos necesarios en *Settings → Secrets and variables → Actions*:
  - `GCP_CREDENTIALS`: JSON de la cuenta de servicio con acceso de lectura a los archivos de Drive.
  - `CAPTA_API_KEY`: llave de escritura de la API ("BigQuery escritura 19 tablas"). Obligatoria.
- Horarios: todos los workflows cada hora, excepto `Ejecución DetalladoDeCanje.yml` (diario 11:00 UTC, 4:00 a. m. Sinaloa).

# BigQuery---Xpark

Cargas horarias de los CSV de Drive a BigQuery (`lookerstudio-consolidacion.DatosLooker_USC_V2`) y, en paralelo, a SQL Server (base `[BigQuery]` en 10.112.42.4) por la API de TI.

- `sql_api_io.py`: carga a SQL Server con reemplazo atómico (`/carga` → lotes → `/confirmar`). Tipos tomados de `sql/Crear_Tablas_BigQuery_DB.sql`.
- Secretos necesarios en *Settings → Secrets and variables → Actions*: `GCP_CREDENTIALS` y `CAPTA_API_KEY` (llave de escritura de la API). Sin `CAPTA_API_KEY` la carga a SQL se omite con aviso.
- Horarios: todos los workflows cada hora, excepto `Ejecución DetalladoDeCanje.yml` (diario 11:00 UTC, 4:00 a. m. Sinaloa).

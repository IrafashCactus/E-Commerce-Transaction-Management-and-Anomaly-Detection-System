# Live read-only Streamlit dashboard

The implemented dashboard is `app.py`. It connects to the Oracle PDB using
`python-oracledb`, opens a read-only transaction, refreshes every 30 seconds, and
displays anomaly totals, rule counts, severity, status, recent findings, and
audit activity. It never runs detection or modifies database records.

The application includes order, payment, shipment/delivery, anomaly,
seller-analysis, investigation, audit-log, and reporting pages. All pages are
read-only. Shared database access and query definitions are in
`db_connection.py` and `queries.py`.

## Configure and run with Docker

Create `innovation/.env` locally:

```dotenv
DB_USER=irafasha
DB_PASS=admin
DB_DSN=host.docker.internal:1521/ecom_pdb
```

Do not commit `.env` or include its password in screenshots. The root
`.gitignore` and this directory's `.dockerignore` exclude environment files.

Run Docker Compose from the repository root:

```powershell
docker compose -f docker-compose.yml config --quiet
docker compose -f docker-compose.yml up -d --build anomaly-dashboard
```

Open `http://localhost:8501`. The Oracle listener and `ecom_pdb` must be
available to the Docker host. If another container already owns port 8501,
resolve that port conflict before starting this Compose project.

## Data and limitations

The dashboard monitors records that upstream systems place in the Oracle
tables. It does not ingest transactions or generate findings. The database
user should be granted only the minimum `SELECT` privileges needed by the
dashboard.
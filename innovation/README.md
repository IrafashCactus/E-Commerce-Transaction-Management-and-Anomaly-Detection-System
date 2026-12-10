# Streamlit dashboard

The implemented dashboard is `app.py`. It connects to the Oracle PDB using
`python-oracledb` and displays anomaly totals, rule counts, severity, status,
recent findings, and audit activity. Its sidebar button invokes
`ANOMALY_PKG.RUN_ALL_DETECTIONS`; use it only when a detection run is
authorized.

The additional page files under `pages/`, service files under `services/`,
`db_connection.py`, and `queries.py` are placeholders. The navigation labels
do not mean those pages are implemented.

## Configure and run with Docker

Create `innovation/.env` locally:

```dotenv
DB_USER=irafasha
DB_PASS=<your Oracle password>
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

The dashboard analyzes the historical Olist dataset (latest purchase date
2018-10-17); it is not a live production monitoring feed. The database-side
package and its current results are documented in the repository-root
`README.md`. Do not rerun detection merely to test the dashboard.
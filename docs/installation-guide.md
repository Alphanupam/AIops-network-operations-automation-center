# Installation and reproduction guide

This repository documents a working **Windows + Docker Desktop** laboratory, not a one-command production installer. The original local Compose files and configuration scripts have not yet all been uploaded. Do not assume that running `docker compose up` from this repository alone will recreate the environment.

## Prerequisites

- Windows with Docker Desktop, Docker Compose and PowerShell
- Python 3 for Zabbix and Grafana configuration scripts
- n8n, Zabbix 7.0, MySQL 8.4, GLPI 12, Grafana, and the Docker network `aiops-zabbix_zabbix_network`
- Groq API credentials, a GLPI automation account, and MySQL credentials configured **locally**, never committed

## Lab endpoints (available on the original host only)

| Service | Local URL |
|---|---|
| Zabbix | http://localhost:8080 |
| n8n | http://localhost:5678 |
| GLPI | http://localhost:8082 |
| Grafana | http://localhost:3000 |
| Application test server | http://localhost:8081 |

Container DNS names `aiops-mysql`, `aiops-glpi`, `aiops-n8n` and `aiops-zabbix-web` resolve when services join the correct Docker network. A browser on the host uses localhost and the mapped port, not the Docker DNS name.

## Deployment sequence

1. Create the Docker bridge network and deploy monitored lab containers, including the two core switches, project network devices, access switch, application, web and database services.
2. Deploy the Zabbix server and web UI with a separate PostgreSQL backend, add hosts, tags, checks and triggers.
3. Deploy MySQL and initialize `aiops_db` using [the exact seven-table schema](../mysql/schema.sql). **Caution:** the schema is a destructive mysqldump containing DROP TABLE statements. Only import into a fresh dedicated test database; never run it against a populated system.
4. Deploy GLPI with its **separate** `glpi_db` schema on the shared MySQL instance; create ticket categories, user and groups.
5. Deploy n8n and import [the sanitized workflow](../n8n/incident-automation.json). Rebind three credentials: MySQL, GLPI custom HTTP authentication and Groq API. The workflow is published only after validating the credentials and endpoint connectivity.
6. Configure Zabbix's webhook media/action to POST alert and recovery payloads to `http://aiops-n8n:5678/webhook/network-alert`. Maintain event IDs and the original `problem_event_id` on recovery.
7. Deploy Grafana, install `alexanderzobnin-zabbix-app`, and configure data sources `aiops-mysql` and `aiops-zabbix` via the Grafana API. Use a MySQL account with SELECT permission only.
8. Create three dashboards: infrastructure health, incident management, and AI/automation analytics. Import the actual exported dashboard JSON from the original host when available.

## Minimal integration checks

- Confirm all Docker containers are reachable by their network names.
- Confirm seven ICMP devices, two HTTP services, one MySQL TCP service are monitored.
- Confirm combined core-switch trigger is active.
- Confirm a new outage creates an `incidents` row and linked GLPI ticket with AI diagnosis or a documented manual fallback.
- Confirm recovery updates GLPI to Solved, records `resolved_at` and `duration_seconds`, and changes the recorded device status.
- Confirm Grafana retrieves Zabbix live metrics and MySQL incident records.

## Security

Do not commit `.env`, tokens, production database dumps, n8n credential exports, or screenshots exposing credentials. Protect the webhook using an authentication mechanism and TLS in a production deployment. The local demonstration webhook was unauthenticated.

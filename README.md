# AI-Powered Network Operations Center (NOC) Automation Platform

An end-to-end Docker-based NOC lab that detects infrastructure outages, classifies incidents, generates AI-assisted troubleshooting recommendations, creates ITSM tickets and synchronizes recovery. Grafana provides operational visibility. The system automates incident handling, not physical repair.

## Architecture

```mermaid
flowchart LR
 I[10 Docker lab devices] --> Z[Zabbix monitoring]
 Z --> N[n8n webhook and routing]
 N <--> M[(MySQL incident ledger)]
 N --> A[Groq GPT-OSS 120B]
 A --> N
 N <--> G[GLPI ticket API]
 Z --> F[Grafana dashboards]
 M --> F
 G --> D[(Separate GLPI schema)]
```

Zabbix uses its own PostgreSQL backend; GLPI and incident storage use separate schemas on the same MySQL instance. Docker provides the simulated infrastructure and service connectivity.

## Technology stack

| Component | Role |
|---|---|
| Docker | Reproducible lab and outage simulation |
| Zabbix | ICMP, HTTP and TCP monitoring, problem and recovery events |
| n8n | 25-node orchestration, validation, routing and API integration |
| MySQL 8.4 | Inventory, event deduplication, incident lifecycle and AI JSON |
| Groq | Cloud inference with `openai/gpt-oss-120b` |
| GLPI | ITSM ticket creation and solved status synchronization |
| Grafana | Infrastructure, incident and AI automation analytics |
| Python / JavaScript / SQL | Configuration scripts, workflow logic and persistence |

## Network topology

### End-user to core, router, switch and server connectivity (conceptual)

This diagram explains the **intended enterprise-style traffic path** for an interviewer: employee devices connect through the access layer, the core aggregates connections, project routers and switches represent separate project segments, and web/application/database servers provide shared services. **Solid arrows are illustrative primary paths; dashed arrows show conceptual alternate connectivity or dependencies, not configured failover.**

```mermaid
flowchart TB
    EU["End Users / Laptops<br/>(conceptual clients)"]
    AS["ACCESS-SW-01<br/>172.18.40.11<br/>Access layer"]
    C1["CORE-SW-01<br/>172.18.10.11"]
    C2["CORE-SW-02<br/>172.18.10.12"]
    AR["PRJ-ALPHA-RTR-01<br/>172.18.20.12"]
    AW["PRJ-ALPHA-SW-01<br/>172.18.20.11"]
    BR["PRJ-BETA-RTR-01<br/>172.18.30.12"]
    BW["PRJ-BETA-SW-01<br/>172.18.30.11"]
    WEB["WEB-SRV-01<br/>172.18.50.12"]
    APP["APP-SRV-01<br/>172.18.50.11"]
    DB["DB-SRV-01<br/>172.18.50.13"]

    EU -->|"User access"| AS
    AS -->|"Primary uplink concept"| C1
    AS -.->|"Alternate uplink concept"| C2
    C1 <-.->|"Core interconnect concept"| C2
    C1 -->|"Project Alpha"| AR
    C2 -.-> AR
    AR --> AW
    C2 -->|"Project Beta"| BR
    C1 -.-> BR
    BR --> BW
    C1 -->|"Shared service access"| WEB
    C2 -.-> WEB
    WEB -->|"Application request concept"| APP
    APP -->|"Database query concept"| DB
    AW -.->|"Project service access"| APP
    BW -.->|"Project service access"| APP
```

**Example user journey:** End user → Access switch → Core network → Web server → Application server → Database server. For project-specific network segments, a path can conceptually extend through a project router and switch.

**What is actually running:** The ten monitored switch/router/server identities are Docker containers on the same bridge network. The switch/router containers do **not** forward user traffic, and there are no emulated end-user laptops, enforced network segments, or verified redundant data-plane paths. The connections above illustrate how a real enterprise network *could* be organized; they are **not** a measured live physical topology. The combined Zabbix core outage trigger correlates simultaneous loss of both core monitoring addresses and raises P1, but does not demonstrate network failover.

### Actual Docker bridge connectivity

```mermaid
flowchart TD
 B[Shared Docker bridge 172.18.0.0/16]
 B --- C1[CORE-SW-01 · 172.18.10.11]
 B --- C2[CORE-SW-02 · 172.18.10.12]
 B --- A1[PRJ-ALPHA-SW-01 · 172.18.20.11]
 B --- A2[PRJ-ALPHA-RTR-01 · 172.18.20.12]
 B --- P1[PRJ-BETA-SW-01 · 172.18.30.11]
 B --- P2[PRJ-BETA-RTR-01 · 172.18.30.12]
 B --- X[ACCESS-SW-01 · 172.18.40.11]
 B --- APP[APP-SRV-01 · 172.18.50.11]
 B --- WEB[WEB-SRV-01 · 172.18.50.12]
 B --- DB[DB-SRV-01 · 172.18.50.13]
```

Alpha and Beta are logical project groups; remaining devices are shared infrastructure. Seven simulated network devices use ICMP, application and web servers use HTTP, database uses TCP 3306. The dual-core trigger detects both core switches unavailable; it does not implement packet forwarding or physical failover.

## Incident lifecycle

```mermaid
flowchart TD
 W[Webhook] --> V[Validate and classify]
 V --> E[Register event in MySQL]
 E --> R{Route incident action}
 R -->|New problem| I[Register incident]
 I --> A[AI diagnosis and validation]
 A --> T[Prepare and create GLPI ticket]
 T --> S[Save and verify ticket link]
 R -->|Recovery| L{Matching open ticket?}
 L -->|Yes| P[PATCH GLPI status 5]
 P --> U[Update incident and duration]
 L -->|No| H[Missing ticket or already resolved]
 R -->|Duplicate or pending| K[Skip or reconcile]
 S --> O[Webhook response]
 U --> O
 H --> O
 K --> O
```

Priority rules: critical P1, high P2, warning P3, informational P4; combined core outage and database outage override to P1, individual core switch outage P2. Recovery links to the original problem event ID. All event timestamps are normalized to IST. AI diagnoses are hypotheses, marked UNVERIFIED and require human approval; AI failure falls back to manual investigation.

[Importable workflow](n8n/incident-automation.json) · [Full node code, prompts and SQL](docs/workflow-explanation.md)

### Example: duplicate event registration

```sql
INSERT INTO incident_events (
    event_id, problem_event_id, device_name, project_name,
    alert_type, severity, priority, device_status, is_recovery,
    source, event_time, detected_at, raw_payload, processing_status, delivery_count
) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,
    CONVERT(FROM_BASE64($13) USING utf8mb4),'RECEIVED',1)
ON DUPLICATE KEY UPDATE delivery_count = delivery_count + 1;
```

The unique `(source,event_id)` key tracks repeated deliveries; processed events are skipped. Pending repeated events require reconciliation.

## Database design

- `projects` — Project inventory
- `devices` — Inventory and event-driven status
- `device_connections` — Logical topology metadata
- `incidents` — Incident state, ticket ID and AI diagnosis
- `incident_events` — Event ledger and duplicate delivery counts
- `device_status_history` — Reserved history table; not written by final workflow
- `incident_impacts` — Reserved impact model; not populated by final workflow

[Every column, SQL type, key and constraint](docs/database-design.md) · [Schema SQL](mysql/schema.sql)

```mermaid
erDiagram
 PROJECTS ||--o{ DEVICES : contains
 DEVICES ||--o{ DEVICE_CONNECTIONS : source
 DEVICES ||--o{ DEVICE_CONNECTIONS : target
 INCIDENTS o|--o{ INCIDENT_EVENTS : links
 DEVICES ||--o{ DEVICE_STATUS_HISTORY : records
 INCIDENTS o|--o{ DEVICE_STATUS_HISTORY : relates
 INCIDENTS ||--o{ INCIDENT_IMPACTS : has
 PROJECTS ||--o{ INCIDENT_IMPACTS : affects
 DEVICES o|--o{ INCIDENT_IMPACTS : affects
```

## Live implementation screenshots

> **Screenshot assets:** The images below are part of the prepared GitHub-ready ZIP but still need to be uploaded to the repository's `screenshots/` directory. Until then, GitHub will show broken image placeholders. The images capture different lab test times.


Screenshots are from different test times; counts are not a single synchronized snapshot.

### Infrastructure Dashboard

![infrastructure-dashboard](screenshots/infrastructure-dashboard.png)

### Incident Dashboard

![incident-dashboard](screenshots/incident-dashboard.png)

### Ai Automation Dashboard

![ai-automation-dashboard](screenshots/ai-automation-dashboard.png)

### Live Router Outage

![live-router-outage](screenshots/live-router-outage.png)

### N8N Workflow

![n8n-workflow](screenshots/n8n-workflow.png)

### Zabbix Monitoring

![zabbix-monitoring](screenshots/zabbix-monitoring.png)

### Glpi Tickets

![glpi-tickets](screenshots/glpi-tickets.png)

See also: [Detailed Zabbix monitoring, trigger correlation and webhook design](docs/zabbix-monitoring.md) · [Known limitations](docs/limitations.md).

## Testing the lab

On the configured Windows Docker host, stop and restart an application or router container. Wait for Zabbix to detect each state before proceeding.

```powershell
docker stop aiops-prj-alpha-rtr-01
# Wait for problem and ticket creation.
docker start aiops-prj-alpha-rtr-01
# Wait for recovery and ticket solved status.
```

Observed evidence: Project Alpha router recovered in 3m 45s in Zabbix; GLPI screenshot shows nine solved tickets including P1 and P2 cases. Check MySQL separately:

```sql
SELECT incident_id, device_name, priority, incident_status,
       glpi_ticket_id, duration_seconds
FROM incidents ORDER BY opened_at DESC;
```

## Setup and configuration

[Setup checklist](docs/installation-guide.md). This repository requires the original local Compose files and configuration scripts for full reproduction. The workflow export and schema are included; credentials and backups are deliberately excluded.

## Limitations

- Shared MySQL failure prevents immediate event persistence and GLPI ticket creation; independent durable buffering is not implemented.
- Duplicate suppression is not an atomic distributed claim; concurrent or interrupted deliveries may require manual reconciliation.
- Recovery response can indicate query execution without confirming affected rows. Verify the database and GLPI status.
- AI recommendations are unverified, not confirmed root cause or automatic remediation. The cloud model receives lab incident metadata.
- Support group is recommended in ticket content; actual assignment depends on GLPI configuration.
- Logical topology is not a real routed network; impact and status-history tables are retained but not populated by the final workflow.
- The webhook is unauthenticated in the isolated lab; production requires authentication, TLS, access controls and resilient services.
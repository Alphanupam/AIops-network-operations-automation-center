# Database design — actual MySQL 8.4 schema

Source of truth: [schema.sql](../mysql/schema.sql), exported from the final `aiops_db` instance. MySQL stores incident events and current incident state. Zabbix keeps its own monitoring database in **PostgreSQL**. GLPI uses **glpi_db**, a separate schema on the same MySQL instance.

## Tables and key columns

### 1. `projects`
`project_id` (PK, INT UNSIGNED), `project_name` (UNIQUE VARCHAR 150), `project_code` (UNIQUE VARCHAR 30), `description` (TEXT), `status` (ACTIVE/INACTIVE), `created_at`, `updated_at`. Records Shared Infrastructure, Project Alpha and Project Beta.

### 2. `devices`
`device_id` (PK), `device_name` (UNIQUE), `container_name` (UNIQUE), `device_type` (SWITCH/ROUTER/SERVER), `device_category`, `project_id` (FK to projects), `ip_address`, `monitoring_address`, `monitoring_protocol`, `monitoring_port`, `criticality` (CRITICAL/HIGH/MEDIUM/LOW), `observed_status`, `current_status`, `support_group`, `location`, `description`, `last_status_change`, `last_checked_at`, `created_at`, `updated_at`.

**Distinction:** `criticality` records device importance; an outage trigger's **severity** reflects the detected condition; incident `priority` determines response urgency. MySQL's `current_status` updates through successful incident automation and can lag behind actual Zabbix monitoring.

### 3. `device_connections`
`connection_id` (PK), `source_device_id` (FK devices), `target_device_id` (FK devices), `connection_type` (PRIMARY_UPLINK/SECONDARY_UPLINK/INTERCONNECT/DOWNLINK), `description`, `created_at`. Has a unique three-column connection key and disallows a device connecting to itself. Models **logical connectivity**, not a real routed network or live traffic failover.

### 4. `incidents`
`id` (numeric PK), `incident_id` (UNIQUE VARCHAR 100), `problem_event_id`, `device_name`, `device_type`, `device_category`, `project_name`, `ip_address`, `alert_type`, `severity`, `priority` (P1–P4), `device_status`, `incident_status` (OPEN/ACKNOWLEDGED/IN_PROGRESS/RESOLVED/CLOSED), `description`, `source`, `opened_at`, `detected_at`, `resolved_at`, `duration_seconds`, `duplicate_count`, `glpi_ticket_id`, `ai_diagnosis` (JSON), `created_at`, `updated_at`.

Unique (`source`, `problem_event_id`) prevents multiple incident identities for the same source problem. The JSON column preserves structured hypotheses, steps, business impact and escalation without requiring multiple child tables.

### 5. `incident_events`
`id` (PK), `event_id`, `incident_id` (nullable FK incidents), `problem_event_id`, `device_name`, `project_name`, `alert_type`, `severity`, `priority`, `device_status`, `is_recovery`, `source`, `event_time`, `detected_at`, `raw_payload` (JSON), `processing_status` (RECEIVED/PROCESSED/DUPLICATE/UNMATCHED/FAILED), `delivery_count`, `created_at`.

Unique (`source`, `event_id`) is the basis of duplicate suppression. Problem and recovery events use distinct event IDs but share a `problem_event_id` value, allowing both to link to one incident.

### 6. `device_status_history`
`history_id` (PK), `device_id` (FK devices), `incident_id` (nullable FK incidents), `previous_status`, `new_status`, `change_reason`, `source`, `event_time`, `created_at`. **Retained but not populated by the final n8n workflow.**

### 7. `incident_impacts`
`impact_id` (PK), `incident_id` (FK incidents), `affected_device_id` (nullable FK devices), `affected_project_id` (FK projects), `affected_service`, `impact_type`, `impact_severity`, `impact_status`, `description`, `impacted_at`, `recovered_at`, `created_at`. **Retained for future impact analysis and not populated by the final workflow.**

## Relationships

```mermaid
erDiagram
  projects ||--o{ devices : contains
  devices ||--o{ device_connections : source
  devices ||--o{ device_connections : target
  incidents o|--o{ incident_events : groups
  devices ||--o{ device_status_history : tracks
  incidents o|--o{ device_status_history : optionally_references
  incidents ||--o{ incident_impacts : has
  projects ||--o{ incident_impacts : affects
```

## Query examples (read-only)

```sql
-- Current incident queue
SELECT incident_id, device_name, priority, incident_status, glpi_ticket_id
FROM incidents
WHERE incident_status IN ('OPEN','ACKNOWLEDGED','IN_PROGRESS')
ORDER BY priority, opened_at DESC;

-- Duplicate delivery investigation
SELECT source, event_id, delivery_count, processing_status
FROM incident_events
WHERE delivery_count > 1
ORDER BY delivery_count DESC;

-- Recorded MTTR, excluding manually closed records without recovery evidence
SELECT AVG(duration_seconds) AS mttr_seconds
FROM incidents
WHERE resolved_at IS NOT NULL AND duration_seconds IS NOT NULL;
```

**Note:** The schema file includes all actual data types, indexes, defaults and constraints; the narrative here is for readers. MySQL session timezone and explicit IST handling should be reviewed when interpreting Grafana time filters.

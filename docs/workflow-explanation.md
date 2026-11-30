# n8n workflow walkthrough

Source: [actual sanitized n8n JSON](../n8n/incident-automation.json), 25 nodes. Importing the workflow requires rebinding credentials, publishing, and configuring Zabbix's event-delivery action. The export contains no active credentials.

## Why n8n?

n8n orchestrates Zabbix alerts, conditional logic, MySQL queries, Groq inference and GLPI REST requests. Python scripts are used separately to provision Zabbix and Grafana through their APIs. JavaScript in n8n handles payload validation, classification, GLPI HTML formatting and AI response parsing. SQL provides durable event identity, incident state and reports.

## Main flow

```mermaid
flowchart LR
  A[Zabbix POST webhook] --> B[Validate/classify]
  B --> C[Insert event]
  C --> D[Retrieve event]
  D --> E[Normalize database response]
  E --> F{Route action}
  F -->|New| G[Register incident]
  G --> H[Groq AI diagnosis]
  H --> I[Validate AI JSON]
  I --> J[Prepare GLPI ticket]
  J --> K[GLPI access token]
  K --> L[POST GLPI ticket]
  L --> M[Extract ticket ID]
  M --> N[Save ID + AI in MySQL]
  N --> O[Verify link]
  O --> R[Respond]
  F -->|Recovery| P[Find original incident]
  P --> Q{Linked active ticket?}
  Q -->|Yes| S[GLPI PATCH Solved]
  S --> T[Update incident + event + device]
  T --> R
  Q -->|No| U[Explain missing/already resolved]
  U --> R
  F -->|Duplicate / pending| R
```

### Entry, validation and priority

`Webhook` accepts `POST /webhook/network-alert`. `Validate and Classify Incident` checks required fields, normalizes the timestamp to `+05:30`, detects UP as recovery, and assigns P1–P4. Explicit rules override default severity for database outage and `CORE_NETWORK_OUTAGE` (P1); individual core switch failure remains P2.

### Event registration and duplicate handling

`Process Incident in MySQL` inserts an event using bound SQL query parameters and `ON DUPLICATE KEY UPDATE delivery_count = delivery_count + 1`. `Retrieve Event Record` reads the stored event. `Normalize Database Response` suppresses already-processed deliveries and classifies repeated in-progress deliveries as pending reconciliation. `Route Incident Action` selects Create Ticket, Resolve Ticket, or fallback.

### New problem branch

`Register Incident` stores an OPEN incident. `AI Incident Diagnosis` calls Groq's `openai/gpt-oss-120b` with event metadata. The prompt demands JSON containing hypotheses, potential impact, ordered troubleshooting, preventive steps and escalation, and explicitly forbids inventing logs or confirmed faults. `Validate AI Diagnosis` checks the structure and incident ID and forces `UNVERIFIED` / human approval. If inference fails, incident processing continues with a manual-investigation fallback.

`Prepare GLPI Ticket` maps device type and project to ITSM category, determines a *recommended* team, escapes HTML, and embeds diagnosis in the ticket body. `Get GLPI Access Token` authenticates to the API. `Create GLPI Ticket` sends POST to `/api.php/v2/Assistance/Ticket`; `Extract GLPI Ticket ID` validates the returned ID. `Save GLPI Ticket ID` writes the association and AI JSON and marks the event processed, while updating the recorded device status. `Verify GLPI Ticket Link` checks the database before sending a success response.

### Recovery branch

`Retrieve GLPI Ticket ID` matches the original `problem_event_id`, source, device, and incident time. `Check Ticket Link` permits only active incidents with a positive GLPI ticket ID. `Get GLPI Recovery Token` authenticates; `Resolve GLPI Ticket` PATCHes the ticket to status 5 (Solved). `Update Recovery in MySQL` records RESOLVED, UP, `resolved_at`, and `duration_seconds`, and marks the recovery event processed. `Handle Missing Ticket` handles missing matches, already resolved incidents, or missing ticket IDs.

### Operational caveats

- n8n cannot perform a truly atomic transaction across MySQL and GLPI. A GLPI creation success followed by DB failure may require reconciliation.
- A repeated event received while the first delivery is incomplete can remain RECEIVED and require manual attention.
- AI diagnosis is a recommendation, not a confirmed root cause or automatic device repair.
- Recovery should be verified in both systems; a successfully executed SQL command does not prove an intended row changed.
- The Zabbix combined trigger can generate a separate major-outage event alongside individual switch events.

## Example SQL: event registration

```sql
INSERT INTO incident_events
  (event_id, problem_event_id, device_name, project_name,
   alert_type, severity, priority, device_status, is_recovery,
   source, event_time, detected_at, raw_payload,
   processing_status, delivery_count)
VALUES
  ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,
   CONVERT(FROM_BASE64($13) USING utf8mb4),'RECEIVED',1)
ON DUPLICATE KEY UPDATE delivery_count=delivery_count+1;
```

## Example JavaScript: priority mapping

```javascript
const priorityMap = {
  critical: 'P1', high: 'P2',
  warning: 'P3', information: 'P4', informational: 'P4'
};
let priority = priorityMap[severity];
if (!isRecovery && (
  alertType === 'CORE_NETWORK_OUTAGE' ||
  (deviceCategory === 'database_server' && deviceStatus === 'DOWN')
)) priority = 'P1';
else if (!isRecovery &&
  deviceCategory === 'core_switch' && deviceStatus === 'DOWN'
) priority = 'P2';
```

See the imported workflow JSON for the complete, exact n8n expressions, SQL, prompt and GLPI HTML template.

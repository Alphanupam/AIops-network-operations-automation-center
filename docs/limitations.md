# Scope and limitations

This is a fully exercised **lab prototype** of automated incident detection, AI-assisted diagnosis, ITSM ticketing and visual analytics. It is not a production-resilient NOC deployment.

- **Logical network only:** Docker containers with fixed IPs simulate outages. No router packet forwarding, redundant switching or network traffic failover is implemented.
- **AI evidence:** Hypotheses are always marked UNVERIFIED. No logs, SNMP sensor evidence or device-console output are automatically provided to the model, and suggested destructive actions require human approval.
- **Central database dependency:** The simulated DB-SRV-01 is also the shared MySQL infrastructure for incident records and GLPI. A MySQL outage can disrupt both event persistence and ticket creation.
- **Cross-system consistency:** GLPI and MySQL updates are not one atomic transaction. Partial failures require incident/ticket reconciliation.
- **Deduplication limitations:** Unique keys and delivery counts suppress common repeats but do not implement an atomic distributed incident-claim queue. Pending delivery rows may remain after workflow failure.
- **Monitoring precision:** A failed ICMP check establishes unreachable monitoring address, not necessarily complete loss of application traffic. HTTP checks establish endpoint health, not full application correctness.
- **Analytics interpretation:** Recorded device statuses can lag Zabbix. MTTR excludes rows without reliable resolution time. AI response success is not root-cause accuracy. Historic failed lab tests remain in event analytics.
- **Security:** The lab webhook was configured without authentication, endpoints were bound for localhost browser access, and local API credentials existed in environment variables and n8n credentials. Production requires TLS, RBAC, secret vaulting, credential rotation, audited change management and network segmentation.

## Potential production enhancements

Independent durable queue and dead-letter handling; replay/reconciliation worker; separate monitoring and application databases; HA Zabbix and n8n services; authenticated webhook; metrics for LLM latency and confidence evaluation; periodic data-quality audits; real network telemetry; service dependency mapping; operational runbooks and alert-noise reduction.

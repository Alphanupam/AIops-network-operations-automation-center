# Zabbix monitoring and trigger design

## Monitoring inventory

| Host | Logical IP | Monitoring |
|---|---|---|
| CORE-SW-01 | 172.18.10.11 | ICMP |
| CORE-SW-02 | 172.18.10.12 | ICMP |
| PRJ-ALPHA-SW-01 | 172.18.20.11 | ICMP |
| PRJ-ALPHA-RTR-01 | 172.18.20.12 | ICMP |
| PRJ-BETA-SW-01 | 172.18.30.11 | ICMP |
| PRJ-BETA-RTR-01 | 172.18.30.12 | ICMP |
| ACCESS-SW-01 | 172.18.40.11 | ICMP |
| APP-SRV-01 | 172.18.50.11 | HTTP scenario |
| WEB-SRV-01 | 172.18.50.12 | HTTP scenario |
| DB-SRV-01 | 172.18.50.13 | TCP 3306 |

**Discovered from the operating environment:** ten hosts, twenty enabled monitoring items, eleven enabled triggers. Seven network availability items use `icmpping[IP]`; each checks every 15s. The two HTTP scenarios expose failed-step, response-time, response-code and transfer metrics. The database uses `net.tcp.service[tcp,172.18.50.13,3306]`.

## Triggers

- Seven individual network triggers: last three ICMP samples all indicate unreachable, Zabbix High (4), n8n P2.
- APP-SRV-01 and WEB-SRV-01: `last(/HOST/web.test.fail[HTTP-Availability])<>0`, High (4), P2.
- DB-SRV-01: `max(/DB-SRV-01/net.tcp.service[tcp,172.18.50.13,3306],#3)=0`, Disaster (5), P1.
- **Combined outage:** both core ICMP triggers simultaneously evaluate DOWN:

```text
(max(/CORE-SW-01/icmpping[172.18.10.11],#3)=0)
and
(max(/CORE-SW-02/icmpping[172.18.10.12],#3)=0)
```

The combined trigger raises a separate **Major Core Network Outage** event; its Zabbix Disaster (5) maps to incident severity `critical` and **P1**. Each core switch's individual trigger is High (4), which maps to **P2**. Therefore, stopping both switches can create three incident records: two individual P2 and one combined P1. This is basic event correlation; no physical failover has been implemented.

## Event delivery

A Zabbix webhook media type and automatic action deliver problem and recovery messages to the n8n production webhook. Every event includes device/project metadata, alert type, severity, source, event time and source IDs. A recovery event references the **original problem event ID** so n8n can update the existing incident, not create a new unrelated one. Normalization maintains `Asia/Kolkata` timestamps, avoiding earlier UTC/IST reporting mistakes.

Python scripts provisioned host metadata, trigger rules, media type, and action configuration via the Zabbix API. This kept the configuration repeatable and reduced manual UI operations.

## Example observed outcome

The Project Alpha router was stopped with `docker stop aiops-prj-alpha-rtr-01`. Zabbix reported `PRJ-ALPHA-RTR-01 Network Outage` and later `RESOLVED` after container restart, with a recorded 3m45s outage. GLPI ticket #9 was created at High priority and later displayed Solved.

## Important distinction

- **Device criticality**: inventory importance, independent of whether the device is currently UP.
- **Zabbix severity**: seriousness of a specific trigger condition.
- **Incident priority**: business triage result after n8n mapping/overrides.
- **GLPI priority**: mapped ITSM field (P1 becomes Very High, P2 becomes High).

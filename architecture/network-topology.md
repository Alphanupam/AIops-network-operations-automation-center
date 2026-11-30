# Logical infrastructure topology

The diagram is an inventory representation of the Docker lab on subnet `172.18.0.0/16`. The switch/router containers are **simulated devices**, not physical forwarding equipment. Static IPs and the logical device connections allow monitoring and outage demonstration; they do not imply implemented routing or HA failover.

```mermaid
flowchart TB
  NET[Docker bridge 172.18.0.0/16]
  subgraph CORE[Shared core network]
    C1[CORE-SW-01<br/>172.18.10.11]
    C2[CORE-SW-02<br/>172.18.10.12]
  end
  subgraph ALPHA[Project Alpha]
    AS[PRJ-ALPHA-SW-01<br/>172.18.20.11]
    AR[PRJ-ALPHA-RTR-01<br/>172.18.20.12]
  end
  subgraph BETA[Project Beta]
    BS[PRJ-BETA-SW-01<br/>172.18.30.11]
    BR[PRJ-BETA-RTR-01<br/>172.18.30.12]
  end
  subgraph SHARED[Shared services]
    ACC[ACCESS-SW-01<br/>172.18.40.11]
    APP[APP-SRV-01<br/>172.18.50.11]
    WEB[WEB-SRV-01<br/>172.18.50.12]
    DB[DB-SRV-01<br/>172.18.50.13]
  end
  NET --- CORE
  NET --- ALPHA
  NET --- BETA
  NET --- SHARED
```

**Monitoring checks:** ICMP for seven network devices; Zabbix HTTP scenarios for application/web; TCP port 3306 for database. Individual core failures use High severity / P2, while the combined core failure trigger evaluates both switches unreachable and emits Disaster/Critical/P1. This compound trigger is alert correlation, not actual network failover.

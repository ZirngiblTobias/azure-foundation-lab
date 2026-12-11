# ADR 0004: Monitoring with Azure Monitor Agent and log search alerts

- Status: Accepted
- Date: 2026-12-11
- Owner: TZ

## Context
The lab VM needs basic security and operations monitoring: detect repeated failed SSH logins
and a nearly full root filesystem, at (almost) zero cost.

## Decision
- Log Analytics workspace log-fdlab-lab-sdc (PerGB2018, 30-day retention, 0.1 GB daily cap).
- Azure Monitor Agent with system-assigned managed identity (the legacy Log Analytics agent is retired).
- Data collection rule dcr-fdlab-linux: syslog facilities auth/authpriv and disk counters
  (% Free Space, % Used Space) every 60 seconds. Template in monitoring/dcr-linux.json.
- Two log search alert rules (15-minute frequency) sending e-mail via action group ag-fdlab-email:
  - alert-ssh-failed-logins: more than 5 failed SSH logins in 15 minutes (severity 2)
  - alert-low-disk-space: average free space on "/" below 15 % (severity 1)
- KQL queries are versioned in monitoring/*.kql; the alert script reads them from there.

## Alternatives considered
- **Metric alerts on guest metrics:** first 10 time series free, but failed logins are log data.
- **Microsoft Sentinel:** much stronger detection, but billed per GB; planned for a later phase.
- **Shorter alert frequency (1–5 min):** faster detection, but significantly more expensive.

## Consequences
- Data volume stays far below the 5 GB monthly free allowance; the daily cap prevents surprises.
- The two alert rules cost roughly 1 USD per month; they can be disabled after the demonstration.
- Detection delay is up to about 20 minutes (ingestion latency plus 15-minute evaluation).
- The e-mail address is passed at runtime (ALERT_EMAIL) and never committed.
- Evidence: both alerts fired during a controlled test (8 invalid SSH logins, 52 GB fill file).
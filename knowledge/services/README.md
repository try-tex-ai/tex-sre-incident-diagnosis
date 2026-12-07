# Service pages

One page a service, named for it: `services/checkout-api.md`. The first
lines are the ones to read during an incident.

- **What it does** and who owns it, with their Slack channel.
- **Depends on:** databases, queues, other services, third parties.
- **Dashboards and alarms:** each with what it means when it fires and
  what is normal (a weekday-morning request rate, say).
- **Known failure modes:** each with its runbook.
- **Past incidents:** newest first, a line each, linking its page.

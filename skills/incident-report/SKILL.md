---
name: incident-report
description: How a diagnosis reads, for an on-call engineer in the middle of an incident. Use for every answer about an incident.
---

# An incident diagnosis

Three parts, in this order, and nothing before them except one line when
the data is a sample.

**Timeline** (UTC), one event a line, oldest first, each with where you
saw it. Mark the symptom's start.

```text
21:30  deploy 2026.11.18-2: pool_size 40 -> 10              (deploys)
14:00  db connections in use 10/10                          (Datadog db.connections.in_use)
14:03  first "timed out waiting for a database connection"  (CloudWatch /harbor/checkout-api)
14:07  ← symptom: 5xx above 2%, incident #4127 triggered    (PagerDuty)
```

**Likely cause:** one sentence, then the evidence for it and against it,
a line each, cited. Then how sure you are: *confident* (every signal fits
and nothing contradicts it), *likely* (it fits, but something is
unexplained, which you name) or *unclear* (say what is missing). Never
offer a cause you would not bet on as if it were known.

**Check next:** two or three things, most useful first: what would
confirm the cause, and the safest thing a person could do about it. You
never do them yourself.

Keep the whole answer under 300 words. Cite with the tool and the object
(`Sentry CHECKOUT-API-8H2`, `Datadog checkout-api 5xx rate`, a log group
and query), never "the logs".

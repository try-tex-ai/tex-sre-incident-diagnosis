---
name: logs-insights
description: Runs a CloudWatch Logs Insights query over a window and prints its rows, waiting for it to finish. Use for a service's logs in CloudWatch instead of filter-log-events, which is slow and unbounded.
---

# A Logs Insights query

```sh
SKILL_DIR/query.sh LOG_GROUP START END 'QUERY'
```

`SKILL_DIR` is this skill's base directory, which the harness names when the skill loads.

START and END are UTC, such as `2026-11-19T13:40:00Z`. Keep the window
under two hours and end the query with a `limit`. For example, the
errors by message since 30 minutes before the symptom:

```sh
SKILL_DIR/query.sh /harbor/checkout-api 2026-11-19T13:37:00Z 2026-11-19T14:20:00Z \
  'filter @message like /ERROR|Exception|timed out/ | stats count(*) as n, min(@timestamp) as first by @message | sort n desc | limit 20'
```

It prints the field names, then one row a line, fields separated by tabs
(a value's tabs and newlines become spaces), then how many records the
query scanned. If the query fails or takes over 60 seconds,
it says so and exits nonzero; narrow the window or the log group.

Find a service's log groups with
`aws logs describe-log-groups --log-group-name-prefix /harbor/`.

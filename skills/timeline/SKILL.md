---
name: timeline
description: Sorts the events of an incident by time and marks which came before the symptom, so a cause is never something that started after it. Use once you have gathered events from the tools.
---

# A timeline

Write the events to `events.txt`, one a line:

```text
2026-11-18 21:30 | deploys | deploy 2026.11.18-2: pool_size 40 -> 10
2026-11-19 14:07 | PagerDuty | incident #4127 triggered: 5xx above 2%
14:03:12 | CloudWatch | first pool timeout
```

A time is `HH:MM` or `HH:MM:SS`, with fractional seconds and a `Z` or
`+00:00` or not, after a `YYYY-MM-DD` date (or `T`) or not. A line with no
date takes `--date`, so give dates when the incident crosses midnight.
Convert every time to UTC first. A line it cannot read is listed as
skipped at the top: fix it and run again. Then:

```sh
SKILL_DIR/timeline.py events.txt --onset "2026-11-19 14:07" --date 2026-11-19
```

`SKILL_DIR` is this skill's base directory, which the harness names when the skill loads.

It prints the events oldest first, with the onset marked, and lists the
changes (deploys, releases, config, flags, migrations) that came before
it, newest first: the candidates. A change after the onset is not the
cause, and the script says so for each one.

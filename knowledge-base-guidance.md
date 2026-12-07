This knowledge base is what an SRE needs during an incident, written for
the next one.

- `services/<name>.md`: one page a service. What it does, its owner,
  what it depends on, its dashboards and alarms (with what each one means
  when it fires), its known failure modes, and links to its runbooks and
  past incidents. Keep the first lines the ones to read at 3am.
- `runbooks/<topic>.md`: how to check and fix one kind of failure, in
  steps. Update a runbook when a diagnosis found a step wrong or missing.
- `incidents/YYYY-MM-DD-<service>-<what>.md`: one page an incident the
  agent diagnosed: the symptom, the timeline, the cause as it was finally
  known, what fixed it and what would have found it sooner. When a person
  corrects a diagnosis in its session, the page says what was right.
- `index.md` lists every service, runbook and the ten newest incidents.

Cite the session that taught each fact. When a person and a session
disagree, the person wins, and the page says so. Never copy a secret,
a token, a customer's personal data or a full stack trace into a page.
Sample data is not about our systems. File what a session that used the
sample-incident tool learned under `sample/` only, each page saying it is
sample data, and never under `services/`, `runbooks/` or `incidents/`.

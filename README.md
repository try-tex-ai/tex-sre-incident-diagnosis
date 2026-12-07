# SRE incident diagnosis

An SRE agent that diagnoses production incidents and changes nothing.
Someone mentions Tex in the incident channel, and it reads PagerDuty,
Datadog, CloudWatch and Sentry, then answers in the thread with a
timeline, the likely cause and what to check next, citing every claim.
A curator files each incident in the `sre` knowledge base, so the next
one starts from what the last one taught. It runs on
[Tex](https://trytex.ai), defined here as Terraform.

## Try it on the sample

You need a Tex org and [Terraform](https://developer.hashicorp.com/terraform/install) 1.11 or later.

1. In Tex, as an admin, open Settings, API tokens, and make a token.
2. Apply it as it is. `sample = true` gives the agent an invented outage
   Tex answers itself, so nothing reaches your systems:

   ```sh
   git clone https://github.com/try-tex-ai/tex-sre-incident-diagnosis
   cd tex-sre-incident-diagnosis
   export TEX_API_KEY=...   # the token
   terraform init
   terraform apply
   ```

3. In Tex, open incident-diagnosis and send it
   `checkout-api is paging: 5xx rate above 2%. What is going on?`

## Use it on your incidents

```sh
cp terraform.tfvars.example terraform.tfvars
```

Set `sample = false`, your `services`, and the tools you use:

- **PagerDuty, Datadog and Sentry** are their vendors' hosted MCP servers.
  After apply, open each tool in Tex and press Connect on the agent's
  row, signing in with a read-only account. `terraform output connect`
  lists them.
- **CloudWatch** is the `aws` CLI, signed by Tex with a role you make:
  [docs/cloudwatch-role.md](docs/cloudwatch-role.md).
- **Slack:** set `incident_channel` to the channel's id, install Tex's
  Slack app in Settings, Slack, and `/invite @Tex` there. A message that
  mentions Tex starts a diagnosis, answered in its thread. Only members
  of your Tex org, matched by their Slack email, can start one, and when
  several agents listen in the channel, the word after the mention names
  the agent.

Leave a tool out with `pagerduty = false`, `sentry = false`,
`datadog_site = null` or no `cloudwatch`.

## Sample

SAMPLE: a real diagnosis of the sample incident goes here.

## How it works

```text
main.tf                        the knowledge base, its curator, the tools and the agent
variables.tf                   sample, Slack channel, tools, services
agents/incident-diagnosis.md   the agent's instructions, naming the tools it has
skills/incident-report/        Markdown: how a diagnosis reads
skills/timeline/timeline.py    Python: sorts the events and marks what came before the symptom
skills/logs-insights/query.sh  Bash: a CloudWatch Logs Insights query, waited for (with cloudwatch only)
knowledge/                     the knowledge base's starting pages: runbooks, page formats
```

The agent reads the knowledge base at `/knowledge_base` and never writes
it: the curator does, after each session, and tidies it at night. Correct
a diagnosis in its session ("it was the read replica, not the pool") and
the curator files the correction. The starting pages in `knowledge/`, and
one a service in `services`, are a seed: once the curator or a person
changes one, a later `terraform apply` leaves it as it is.

Each skill loads read-only, as a Claude Code or Codex skill. The sandbox has bash, Python 3
and the `aws` CLI.

## What it is not

It diagnoses; it does not fix. It never acknowledges, resolves or
deploys, and it should be connected with read-only accounts so it cannot.
A diagnosis is a model's reading of the evidence it could reach: it says
how sure it is, and a person decides.

[docs/safety.md](docs/safety.md) says what the agent can reach and spend.

## License

MIT

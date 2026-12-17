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

The agent's answer to the message above, from a real run on 2026-12-17
with `sample = true`. Acme Corp and its outage are invented; the
diagnosis is the agent's. […] marks what we cut.

> *This is sample data (an invented Acme Corp outage from Tex's demo tools).*
>
> **Timeline** (UTC)
> ```text
> 12-16 21:30  deploy 2026.12.16-2: pool_size 40 -> 10, statement_timeout 30s -> 10s   (deploys)
> 13:40        DB connections 6/10, 1,210 req/min                    (Datadog db.connections.in_use, checkout.requests)
> 13:50        DB connections 8/10, 1,480 req/min                    (Datadog)
> 13:58:41     first "waited 1.2s for a database connection"         (CloudWatch /acme/checkout-api)
> 14:00        DB connections 10/10; checkout-db-connections-high    (Datadog; CloudWatch alarm)
> 14:03:12     first pool timeout + first POST /v1/checkout 503      (CloudWatch; Sentry CHECKOUT-API-8H2)
> 14:05        p99 latency above 2s                                  (Datadog checkout-api p99 latency)
> 14:06:30     charge succeeded but invoice write failed             (Sentry CHECKOUT-API-8H5)
> 14:07        ← symptom: 5xx above 2%, incident #4127 triggered     (PagerDuty)
> ```
>
> **Likely cause:** the DB connection pool is too small. Deploy 2026.12.16-2 cut it from 40 to 10. Traffic is normal for this time of day, and at 14:00 it needed more than 10 connections.
>
> - For: before the deploy, peak use at this hour was 24 connections. Now use is pinned at 10/10 from 14:00 (Datadog `db.connections.in_use`).
> - For: the top error is `QueuePool limit of size 10 overflow 0 reached`, with 1,906 events on release 2026.12.16-2 (Sentry CHECKOUT-API-8H2).
> - For: the 503s say "database unavailable" after waiting 5s for a connection (CloudWatch).
> - For: the other suspects are healthy. Stripe errors are at 0.2% and its p99 is flat around 0.31s. DB CPU is 22%, host CPU and memory are fine, and all 6 of 6 hosts behind the load balancer are healthy.
> - Against: nothing contradicts it. Request rate is 1,940/min, inside the normal range for this hour (1,800 to 2,100).
>
> **How sure:** confident.
>
> **Check next**
> 1. **Customer impact:** 24 customers were charged but their invoice wasn't saved. The log says these were queued for retry (Sentry CHECKOUT-API-8H5). Check the retries go through once the pool recovers.
> 2. **The fix:** it's someone's call to roll back 2026.12.16-2 or set pool_size back to about 40. Lee Park made that deploy for the new read replica. Before raising the pool, check checkout-db's `max_connections` can take 6 hosts × 40.
> 3. **The other setting:** the same deploy cut statement_timeout from 30s to 10s. Look for queries that now hit the 10s limit, so it doesn't cause a second round of errors.
>
> […]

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

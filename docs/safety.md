# What the agent can and cannot do

- **It changes nothing.** Its instructions forbid acknowledging,
  resolving, muting, paging or deploying. That is an instruction to a
  model, so the tools are what bound it: connect PagerDuty, Datadog and
  Sentry for the agent with a read-only account, and give the CloudWatch
  role only reads ([cloudwatch-role.md](cloudwatch-role.md)). To make a
  write impossible rather than forbidden, set a `policies` entry of
  `never` on a tool's write functions in `main.tf`'s `tools` block, or on
  the tool's page in Tex.
- **Credentials stay out of the sandbox.** Tex adds each tool's token to
  its calls outside the sandbox, and signs the aws CLI's requests with a
  session of your role there. The sandbox holds stand-ins only.
- **The network.** The sandbox reaches Tex only. The aws CLI reaches
  CloudWatch Logs and CloudWatch in your region through Tex, and nothing
  else in AWS.
- **Where it answers.** In its session in Tex, and, with
  `incident_channel` set, in the Slack thread of the message that
  mentioned it. It posts nowhere else.
- **The sample.** With `sample = true`, its only tool is Tex's invented
  outage. Every answer from it says it is sample data, and the curator is told to file what it learns under `sample/`,
  apart from your services.
- **Spend.** At most 50 sessions a day and 2M tokens a session
  (`budget` in `main.tf`). The curator spends at most 2.5M tokens a day.
- **The knowledge base is yours.** Its starting pages come from
  `knowledge/` and `services`. Once the curator or a person changes a
  page, a later `terraform apply` leaves it as it is, and removing it
  from the configuration deletes nothing. `terraform destroy` deletes the
  agent, its tools and the knowledge base.

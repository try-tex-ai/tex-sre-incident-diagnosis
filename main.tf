locals {
  # Which of the tools below the agent has. With sample on, it has only
  # the sample, so a trial run never reaches your own systems.
  has = {
    sample     = var.sample
    pagerduty  = !var.sample && var.pagerduty
    datadog    = !var.sample && var.datadog_site != null
    sentry     = !var.sample && var.sentry
    cloudwatch = !var.sample && var.cloudwatch != null
  }

  skills = concat(
    ["incident-report", "timeline"],
    local.has.cloudwatch ? ["logs-insights"] : [],
  )

  skill_files = {
    for s in local.skills : s => {
      for f in fileset("${path.module}/skills/${s}", "**") :
      f => file("${path.module}/skills/${s}/${f}")
    }
  }

  executable = {
    "timeline"      = ["timeline.py"]
    "logs-insights" = ["query.sh"]
  }
}

resource "tex_knowledge_base" "sre" {
  name        = "${var.name_prefix}${var.knowledge_base}"
  description = "What the SRE agent knows about our services: their alarms, dashboards, owners, runbooks and past incidents."
  guidance    = file("${path.module}/knowledge-base-guidance.md")

  curator {
    model          = var.curator_model
    tokens_per_day = 2500000
  }

  # Starting pages. Once the curator or a person changes one, it is
  # theirs: a later apply leaves it as it is.
  seed = merge(
    {
      for f in fileset("${path.module}/knowledge", "**/*.md") :
      f => file("${path.module}/knowledge/${f}")
    },
    {
      "index.md" = templatefile("${path.module}/knowledge/index.md.tftpl", { services = var.services })
    },
    {
      for s in var.services :
      "services/${s.name}.md" => templatefile("${path.module}/knowledge/services/service.md.tftpl", s)
    },
  )
}

# The sample: an invented outage of a made-up app's checkout, answered by
# Tex itself. Every answer says it is sample data.
resource "tex_tool" "sample" {
  count  = local.has.sample ? 1 : 0
  name   = "${var.name_prefix}sample-incident"
  sample = "incident"
}

# Each MCP tool below is the vendor's own hosted server. After apply, an
# admin opens the tool in Tex and presses Connect on the agent's row, so
# the agent reads with the account that sign-in grants.
resource "tex_tool" "pagerduty" {
  count = local.has.pagerduty ? 1 : 0
  name  = "${var.name_prefix}pagerduty"
  url   = "https://mcp.pagerduty.com/mcp"
  connect {}
}

resource "tex_tool" "datadog" {
  count = local.has.datadog ? 1 : 0
  name  = "${var.name_prefix}datadog"
  url   = "https://mcp.${var.datadog_site}/api/unstable/mcp-server/mcp"
  connect {}
}

resource "tex_tool" "sentry" {
  count = local.has.sentry ? 1 : 0
  name  = "${var.name_prefix}sentry"
  url   = "https://mcp.sentry.dev/mcp"
  connect {}
}

# The aws CLI in the sandbox, signed outside it: Tex assumes the role for
# each session and signs requests to these hosts, so no AWS key enters the
# sandbox. The env values are stand-ins the CLI needs to start.
resource "tex_tool" "cloudwatch" {
  count = local.has.cloudwatch ? 1 : 0
  name  = "${var.name_prefix}cloudwatch"

  cli {
    hosts = [
      for service in ["logs", "monitoring"] : {
        host        = "${service}.${var.cloudwatch.region}.amazonaws.com"
        auth        = "aws"
        aws_service = service
        aws_region  = var.cloudwatch.region
      }
    ]
    aws_role = var.cloudwatch.role
    env = {
      AWS_ACCESS_KEY_ID     = "GLENPROXYINJECTED"
      AWS_SECRET_ACCESS_KEY = "glen-proxy-injected"
      AWS_REGION            = var.cloudwatch.region
      AWS_PAGER             = "cat"
    }
  }
}

resource "tex_agent" "incident_diagnosis" {
  name           = "${var.name_prefix}incident-diagnosis"
  model          = var.model
  knowledge_base = tex_knowledge_base.sre.name
  instructions = templatefile("${path.module}/agents/incident-diagnosis.md", {
    has    = local.has
    region = try(var.cloudwatch.region, "")
  })

  dynamic "trigger" {
    for_each = var.incident_channel == null ? [] : [var.incident_channel]
    content {
      slack = trigger.value
    }
  }

  tools {
    mcp = concat(
      [for t in tex_tool.sample : { server = t.name, as = null }],
      [for t in tex_tool.pagerduty : { server = t.name, as = "agent" }],
      [for t in tex_tool.datadog : { server = t.name, as = "agent" }],
      [for t in tex_tool.sentry : { server = t.name, as = "agent" }],
      [for t in tex_tool.cloudwatch : { server = t.name, as = null }],
    )
  }

  budget {
    sessions_per_day   = 50
    tokens_per_session = 2000000
    max_turns          = 60
  }

  lifecycle {
    precondition {
      condition     = anytrue(values(local.has))
      error_message = "The agent has no tool: set sample = true, or turn on at least one of pagerduty, datadog_site, sentry and cloudwatch."
    }
  }

  dynamic "skill" {
    for_each = local.skills
    content {
      name       = skill.value
      files      = local.skill_files[skill.value]
      executable = lookup(local.executable, skill.value, null)
    }
  }
}

output "agent" {
  description = "The agent to message, or to mention in the incident channel."
  value       = tex_agent.incident_diagnosis.name
}

output "connect" {
  description = "The tools an admin connects for the agent in Tex: open each, then Connect on the agent's row."
  value       = concat(tex_tool.pagerduty[*].name, tex_tool.datadog[*].name, tex_tool.sentry[*].name)
}

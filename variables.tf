variable "sample" {
  description = "Try the agent on an invented outage first: it gets a sample tool Tex answers itself, with an incident, metrics, logs, errors and deploys, and none of the tools below. Set it to false to use your own."
  type        = bool
  default     = true
}

variable "incident_channel" {
  description = "A Slack channel's id, such as C0123ABCD. A message there that mentions Tex starts a diagnosis, answered in the message's thread. Unset, you message the agent in Tex."
  type        = string
  default     = null
}

variable "pagerduty" {
  description = "Give the agent PagerDuty's MCP server: incidents, their alerts and timelines, and who is on call."
  type        = bool
  default     = true
}

variable "datadog_site" {
  description = "Your Datadog site, such as datadoghq.com or datadoghq.eu, for Datadog's MCP server: monitors, metrics and logs. null leaves Datadog out."
  type        = string
  default     = "datadoghq.com"
}

variable "sentry" {
  description = "Give the agent Sentry's MCP server: issues, their first-seen time and release."
  type        = bool
  default     = true
}

variable "cloudwatch" {
  description = "Let the agent read CloudWatch alarms, metrics and logs with the aws CLI. role is an IAM role whose name begins glen-tool-, which Tex assumes for each session: its policy is all the agent may do, so give it only reads (docs/cloudwatch-role.md). null leaves CloudWatch out."
  type = object({
    role   = string
    region = string
  })
  default = null
}

variable "services" {
  description = "Your services, each a starting page in the knowledge base: its name, the team that owns it and a line on what it does. The curator adds their alarms, dashboards and past incidents as it learns them."
  type = list(object({
    name  = string
    owner = string
    about = string
  }))
  default = []
  validation {
    condition     = alltrue([for s in var.services : can(regex("^[a-z0-9][a-z0-9-]*$", s.name))])
    error_message = "A service's name is lowercase letters, digits and dashes, such as checkout-api: it names its page."
  }
}

variable "knowledge_base" {
  description = "The knowledge base's name, after name_prefix."
  type        = string
  default     = "sre"
}

variable "name_prefix" {
  description = "Put before the names of the knowledge base, the agent and its tools, such as \"test-\", to apply this beside another copy."
  type        = string
  default     = ""
}

variable "model" {
  description = "The agent's model."
  type        = string
  default     = "claude-opus-5-5"
}

variable "curator_model" {
  description = "The curator's model, which files each diagnosis and tidies the pages at night."
  type        = string
  default     = "claude-sonnet-5-5"
}

variable "name_prefix" {
  description = "Short prefix used in resource names, for example bank-dev."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "location_short" {
  description = "Short region code used in names, for example cin."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for monitoring resources."
  type        = string
}

variable "log_retention_days" {
  description = "Log Analytics retention in days."
  type        = number
  default     = 30
}

variable "daily_quota_gb" {
  description = "Daily ingestion cap in GB (-1 for none). A cap keeps a demo from running up a bill."
  type        = number
  default     = -1
}

variable "alert_email_addresses" {
  description = "Email addresses in the platform action group."
  type        = list(string)
  default     = []
}

variable "service_health_locations" {
  description = "Region display names watched by the Service Health alert."
  type        = list(string)
  default     = ["Global", "Central India"]
}

variable "diagnostic_targets" {
  description = "Resources whose diagnostics go to Log Analytics. Keys must be static; log_categories null means all."
  type = map(object({
    resource_id    = string
    log_categories = optional(list(string))
    metrics        = optional(bool, true)
  }))
  default = {}
}

variable "metric_alerts" {
  description = "Metric alerts routed to the platform action group."
  type = map(object({
    scope            = string
    description      = string
    metric_namespace = string
    metric_name      = string
    aggregation      = string
    operator         = string
    threshold        = number
    severity         = optional(number, 2)
    window_size      = optional(string, "PT15M")
  }))
  default = {}
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

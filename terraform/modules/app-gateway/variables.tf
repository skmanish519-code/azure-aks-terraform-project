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
  description = "Resource group for the gateway (the hub resource group)."
  type        = string
}

variable "subnet_id" {
  description = "Dedicated Application Gateway subnet in the hub."
  type        = string
}

variable "availability_zones" {
  description = "Availability zones. Empty list for no zones."
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "backend_fqdns" {
  description = "Backend FQDNs (the web app hostname, resolved privately through its private endpoint)."
  type        = list(string)
}

variable "waf_mode" {
  description = "WAF mode: Detection or Prevention."
  type        = string
  default     = "Prevention"

  validation {
    condition     = contains(["Detection", "Prevention"], var.waf_mode)
    error_message = "waf_mode must be Detection or Prevention."
  }
}

variable "min_capacity" {
  description = "Minimum autoscale capacity units."
  type        = number
  default     = 0
}

variable "max_capacity" {
  description = "Maximum autoscale capacity units."
  type        = number
  default     = 2
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

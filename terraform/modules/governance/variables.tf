variable "name_prefix" {
  description = "Short prefix used in resource names, for example bank-dev."
  type        = string
}

variable "environment" {
  description = "Environment name (dev, prod)."
  type        = string
}

variable "display_name_prefix" {
  description = "Display name of the root management group."
  type        = string
  default     = "Demo Bank Landing Zone"
}

variable "create_management_groups" {
  description = "Create the management group hierarchy. Needs Management Group Contributor at the parent scope."
  type        = bool
  default     = true
}

variable "parent_management_group_id" {
  description = "Parent of the root management group. Null uses the tenant root group."
  type        = string
  default     = null
}

variable "associate_subscription" {
  description = "Move the current subscription under the corp management group and assign policy there. When false, policy is assigned at subscription scope."
  type        = bool
  default     = false
}

variable "allowed_locations" {
  description = "Azure regions resources may be created in."
  type        = list(string)
}

variable "required_tags" {
  description = "Tag names every resource group must carry."
  type        = list(string)
  default     = ["environment", "owner", "cost_center", "data_classification"]
}

variable "public_ip_policy_effect" {
  description = "Effect of the deny-public-IP policy (Audit, Deny or Disabled)."
  type        = string
  default     = "Deny"

  validation {
    condition     = contains(["Audit", "Deny", "Disabled"], var.public_ip_policy_effect)
    error_message = "public_ip_policy_effect must be Audit, Deny or Disabled."
  }
}

variable "required_tag_policy_effect" {
  description = "Effect of the required-tags policy (Audit, Deny or Disabled)."
  type        = string
  default     = "Deny"

  validation {
    condition     = contains(["Audit", "Deny", "Disabled"], var.required_tag_policy_effect)
    error_message = "required_tag_policy_effect must be Audit, Deny or Disabled."
  }
}

variable "policy_excluded_scopes" {
  description = "Resource IDs (for example the hub resource group) excluded from the baseline initiative."
  type        = list(string)
  default     = []
}

variable "monthly_budget_amount" {
  description = "Monthly subscription budget in the billing currency."
  type        = number
}

variable "budget_start_date" {
  description = "First day of the budget period, RFC3339, on the first of a month (for example 2027-01-01T00:00:00Z)."
  type        = string
  default     = "2027-01-01T00:00:00Z"

  validation {
    condition     = can(regex("^\\d{4}-\\d{2}-01T00:00:00Z$", var.budget_start_date))
    error_message = "budget_start_date must be the first day of a month, for example 2027-01-01T00:00:00Z."
  }
}

variable "budget_contact_emails" {
  description = "Email addresses notified by the budget."
  type        = list(string)
  default     = []
}

variable "budget_action_group_ids" {
  description = "Action group IDs notified by the budget."
  type        = list(string)
  default     = []
}

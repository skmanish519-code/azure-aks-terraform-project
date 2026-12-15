variable "unique_suffix" {
  description = "3 to 6 lowercase letters or digits that make global names unique (set TF_VAR_unique_suffix in CI)."
  type        = string
}

variable "location" {
  description = "Azure region (programmatic name)."
  type        = string
  default     = "centralindia"
}

variable "location_display_name" {
  description = "Region display name, for the Service Health alert."
  type        = string
  default     = "Central India"
}

variable "vm_admin_ssh_public_key" {
  description = "OpenSSH public key for the jumpbox break-glass user (set TF_VAR_vm_admin_ssh_public_key in CI)."
  type        = string
}

variable "alert_email_addresses" {
  description = "Emails for alerts and the budget."
  type        = list(string)
  default     = []
}

variable "security_contact_email" {
  description = "Defender for Cloud alert contact (null to skip)."
  type        = string
  default     = null
}

variable "admin_group_member_object_ids" {
  description = "Entra object IDs added to the platform admin group."
  type        = list(string)
  default     = []
}

variable "monthly_budget_amount" {
  description = "Monthly subscription budget."
  type        = number
  default     = 2500
}

variable "create_management_groups" {
  description = "Create the management group hierarchy (needs tenant-level rights)."
  type        = bool
  default     = true
}

variable "associate_subscription_with_management_group" {
  description = "Move the subscription under the corp management group."
  type        = bool
  default     = false
}

# Expensive resources: all off by default ------------------------------------

variable "enable_firewall" {
  description = "Azure Firewall Standard (about USD 900 a month)."
  type        = bool
  default     = false
}

variable "enable_bastion" {
  description = "Azure Bastion (about USD 140 a month for Basic)."
  type        = bool
  default     = false
}

variable "enable_app_gateway" {
  description = "Application Gateway WAF v2 (about USD 330 a month)."
  type        = bool
  default     = false
}

variable "enable_apim" {
  description = "API Management Developer tier (about USD 50 a month, ~45 minutes to create)."
  type        = bool
  default     = false
}

variable "enable_vpn_gateway" {
  description = "VPN gateway VpnGw1AZ (about USD 265 a month)."
  type        = bool
  default     = false
}

variable "enable_databricks" {
  description = "Premium Databricks workspace (no idle charge; clusters bill when running)."
  type        = bool
  default     = false
}

variable "enable_managed_grafana" {
  description = "Azure Managed Grafana Standard."
  type        = bool
  default     = false
}

variable "enable_pim" {
  description = "PIM-eligible Contributor for the admin group (needs Entra ID P2)."
  type        = bool
  default     = false
}

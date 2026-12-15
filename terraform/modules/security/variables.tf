variable "name_prefix" {
  description = "Short prefix used in resource names, for example bank-dev."
  type        = string
}

variable "environment" {
  description = "Environment name (dev, prod)."
  type        = string
}

variable "unique_suffix" {
  description = "Short lowercase suffix that makes global names unique."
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
  description = "Resource group for security resources."
  type        = string
}

variable "admin_group_member_object_ids" {
  description = "Object IDs of users added to the platform admin group."
  type        = list(string)
  default     = []
}

variable "enable_pim" {
  description = "Make the admin group eligible (through PIM) for Contributor on the subscription. Needs Entra ID P2."
  type        = bool
  default     = false
}

variable "pim_eligibility_days" {
  description = "How long the PIM eligibility lasts."
  type        = number
  default     = 365
}

variable "managed_identities" {
  description = "User-assigned managed identities to create, by short name."
  type        = list(string)
  default     = ["aks", "workload"]
}

variable "key_vault_soft_delete_days" {
  description = "Days a deleted Key Vault is kept (7 to 90). Purge protection is always on."
  type        = number
  default     = 90
}

variable "private_endpoint_subnet_id" {
  description = "Subnet for the Key Vault private endpoint."
  type        = string
}

variable "key_vault_private_dns_zone_id" {
  description = "ID of the privatelink.vaultcore.azure.net zone."
  type        = string
}

variable "defender_plans" {
  description = "Defender for Cloud plans to enable (resource type => sub-plan, or null for the default sub-plan)."
  type        = map(string)
  default = {
    KeyVaults = null
    Arm       = null
  }
}

variable "security_contact_email" {
  description = "Email that receives Defender for Cloud alerts. Null skips the contact."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

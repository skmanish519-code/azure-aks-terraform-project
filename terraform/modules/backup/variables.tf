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
  description = "Resource group for the vault."
  type        = string
}

variable "storage_mode_type" {
  description = "Vault redundancy: LocallyRedundant, ZoneRedundant or GeoRedundant (GeoRedundant also enables cross-region restore)."
  type        = string
  default     = "LocallyRedundant"
}

variable "immutability" {
  description = "Vault immutability: Disabled, Unlocked or Locked (Locked cannot be undone)."
  type        = string
  default     = "Unlocked"
}

variable "timezone" {
  description = "Time zone of the backup schedule."
  type        = string
  default     = "India Standard Time"
}

variable "backup_time" {
  description = "Daily backup time (HH:MM)."
  type        = string
  default     = "23:00"
}

variable "daily_retention_count" {
  description = "Daily recovery points kept."
  type        = number
  default     = 7
}

variable "weekly_retention_count" {
  description = "Weekly recovery points kept."
  type        = number
  default     = 4
}

variable "monthly_retention_count" {
  description = "Monthly recovery points kept."
  type        = number
  default     = 3
}

variable "protected_vm_ids" {
  description = "VMs to back up, keyed by a static name."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

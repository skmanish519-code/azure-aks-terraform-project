variable "name_prefix" {
  description = "Short prefix used in resource names, for example bank-dev."
  type        = string
}

variable "name" {
  description = "Short VM role name, for example jump."
  type        = string
  default     = "jump"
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
  description = "Resource group for the VM."
  type        = string
}

variable "subnet_id" {
  description = "Subnet for the VM NIC (no public IP)."
  type        = string
}

variable "size" {
  description = "VM size."
  type        = string
  default     = "Standard_B2s_v2"
}

variable "zone" {
  description = "Availability zone, or null."
  type        = string
  default     = null
}

variable "admin_username" {
  description = "Local admin user name (break-glass only; day-to-day sign-in uses Entra ID)."
  type        = string
  default     = "azureuser"
}

variable "admin_ssh_public_key" {
  description = "SSH public key for the local admin user (public keys are not secret)."
  type        = string

  validation {
    condition     = can(regex("^(ssh-rsa|ssh-ed25519|ecdsa-sha2-nistp256) ", var.admin_ssh_public_key))
    error_message = "admin_ssh_public_key must be an OpenSSH public key."
  }
}

variable "admin_group_object_id" {
  description = "Entra group allowed to sign in as administrator."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

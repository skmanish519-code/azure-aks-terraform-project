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
  description = "Resource group for the hub (connectivity) resources."
  type        = string
}

variable "address_space" {
  description = "Hub VNet address space, at least a /16 or /20, for example 10.0.0.0/16."
  type        = string
}

variable "spoke_address_spaces" {
  description = "Spoke address spaces allowed through the firewall."
  type        = list(string)
}

variable "availability_zones" {
  description = "Availability zones for zonal resources. Empty list for regions without zones."
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "enable_firewall" {
  description = "Deploy Azure Firewall Standard and its policy (about USD 900 a month)."
  type        = bool
  default     = false
}

variable "enable_bastion" {
  description = "Deploy Azure Bastion."
  type        = bool
  default     = false
}

variable "bastion_sku" {
  description = "Bastion SKU: Basic, or Standard for native client tunnelling."
  type        = string
  default     = "Basic"

  validation {
    condition     = contains(["Basic", "Standard"], var.bastion_sku)
    error_message = "bastion_sku must be Basic or Standard."
  }
}

variable "enable_vpn_gateway" {
  description = "Deploy a route-based VPN gateway (creation takes 30 to 45 minutes)."
  type        = bool
  default     = false
}

variable "vpn_gateway_sku" {
  description = "VPN gateway SKU (zone-redundant AZ SKUs)."
  type        = string
  default     = "VpnGw1AZ"
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

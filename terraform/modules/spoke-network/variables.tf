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
  description = "Resource group for spoke VNets, NSGs, route tables and private DNS zones."
  type        = string
}

variable "spokes" {
  description = "Spoke VNets keyed by short name, each with its address space and subnets."
  type = map(object({
    address_space = string
    subnets = map(object({
      address_prefix                    = string
      route_via_firewall                = optional(bool, true)
      create_nsg                        = optional(bool, true)
      service_endpoints                 = optional(list(string), [])
      private_endpoint_network_policies = optional(string, "Enabled")
      delegation = optional(object({
        name         = string
        service_name = string
        actions      = list(string)
      }))
      nsg_rules = optional(list(object({
        name                       = string
        priority                   = number
        direction                  = string
        access                     = string
        protocol                   = string
        destination_port_range     = string
        source_address_prefix      = string
        destination_address_prefix = string
      })), [])
    }))
  }))
}

variable "hub_vnet_id" {
  description = "Hub VNet ID."
  type        = string
}

variable "hub_vnet_name" {
  description = "Hub VNet name."
  type        = string
}

variable "hub_resource_group_name" {
  description = "Hub VNet resource group."
  type        = string
}

variable "hub_gateway_id" {
  description = "Hub VPN gateway ID. When set, spokes use the remote gateway through peering."
  type        = string
  default     = null
}

variable "route_via_firewall" {
  description = "Send spoke egress (0.0.0.0/0) to the hub firewall. Must be known at plan time, so pass the enable_firewall flag."
  type        = bool
  default     = false
}

variable "firewall_private_ip" {
  description = "Private IP of the hub firewall (required when route_via_firewall is true)."
  type        = string
  default     = null
}

variable "private_dns_zones" {
  description = "Private DNS zones to create and link to the hub and all spokes."
  type        = list(string)
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

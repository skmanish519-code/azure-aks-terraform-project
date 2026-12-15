output "vnet_id" {
  description = "Hub VNet ID."
  value       = azurerm_virtual_network.hub.id
}

output "vnet_name" {
  description = "Hub VNet name."
  value       = azurerm_virtual_network.hub.name
}

output "resource_group_name" {
  description = "Hub resource group name."
  value       = var.resource_group_name
}

output "app_gateway_subnet_id" {
  description = "Subnet reserved for the Application Gateway."
  value       = azurerm_subnet.app_gateway.id
  depends_on  = [azurerm_subnet_network_security_group_association.app_gateway]
}

output "shared_subnet_id" {
  description = "Shared services subnet ID."
  value       = azurerm_subnet.shared.id
}

output "firewall_private_ip" {
  description = "Private IP of Azure Firewall, used as the next hop from the spokes (null when disabled)."
  value       = var.enable_firewall ? azurerm_firewall.this[0].ip_configuration[0].private_ip_address : null
}

output "firewall_id" {
  description = "Azure Firewall ID (null when disabled)."
  value       = var.enable_firewall ? azurerm_firewall.this[0].id : null
}

output "firewall_policy_id" {
  description = "Firewall policy ID (null when disabled)."
  value       = var.enable_firewall ? azurerm_firewall_policy.this[0].id : null
}

output "bastion_id" {
  description = "Bastion host ID (null when disabled)."
  value       = var.enable_bastion ? azurerm_bastion_host.this[0].id : null
}

output "vpn_gateway_id" {
  description = "VPN gateway ID (null when disabled)."
  value       = var.enable_vpn_gateway ? azurerm_virtual_network_gateway.vpn[0].id : null
}

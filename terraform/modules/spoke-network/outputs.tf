output "vnet_ids" {
  description = "Spoke VNet IDs by spoke key."
  value       = { for k, v in azurerm_virtual_network.spoke : k => v.id }
}

output "subnet_ids" {
  description = "Subnet IDs keyed by <spoke>-<subnet>. Waits for NSG and route table associations."
  value       = { for k, s in azurerm_subnet.this : k => s.id }
  depends_on = [
    azurerm_subnet_network_security_group_association.this,
    azurerm_subnet_route_table_association.this,
    azurerm_virtual_network_peering.spoke_to_hub,
  ]
}

output "nsg_association_ids" {
  description = "Subnet to NSG association IDs keyed by <spoke>-<subnet> (Databricks needs them)."
  value       = { for k, a in azurerm_subnet_network_security_group_association.this : k => a.id }
}

output "subnet_names" {
  description = "Subnet names keyed by <spoke>-<subnet>."
  value       = { for k, s in azurerm_subnet.this : k => s.name }
}

output "private_dns_zone_ids" {
  description = "Private DNS zone IDs keyed by zone name."
  value       = { for k, z in azurerm_private_dns_zone.this : k => z.id }
  depends_on  = [azurerm_private_dns_zone_virtual_network_link.this]
}

output "route_table_ids" {
  description = "Route table IDs by spoke key (empty when traffic is not routed via the firewall)."
  value       = { for k, r in azurerm_route_table.spoke : k => r.id }
}

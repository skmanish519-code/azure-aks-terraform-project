output "vm_id" {
  description = "VM ID."
  value       = azurerm_linux_virtual_machine.this.id
}

output "vm_name" {
  description = "VM name."
  value       = azurerm_linux_virtual_machine.this.name
}

output "private_ip_address" {
  description = "Private IP of the VM."
  value       = azurerm_network_interface.this.private_ip_address
}

output "principal_id" {
  description = "Principal ID of the VM's managed identity."
  value       = azurerm_linux_virtual_machine.this.identity[0].principal_id
}

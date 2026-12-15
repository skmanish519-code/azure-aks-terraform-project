output "root_management_group_id" {
  description = "ID of the root management group (null when management groups are not created)."
  value       = var.create_management_groups ? azurerm_management_group.root[0].id : null
}

output "management_group_ids" {
  description = "Management group IDs by short name."
  value = var.create_management_groups ? merge(
    { for k, mg in azurerm_management_group.child : k => mg.id },
    { for k, mg in azurerm_management_group.platform_child : k => mg.id },
    { for k, mg in azurerm_management_group.landingzone_child : k => mg.id },
  ) : {}
}

output "baseline_initiative_id" {
  description = "ID of the baseline policy initiative."
  value       = azurerm_policy_set_definition.baseline.id
}

output "budget_id" {
  description = "ID of the subscription budget."
  value       = azurerm_consumption_budget_subscription.this.id
}

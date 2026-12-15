output "key_vault_id" {
  description = "Key Vault ID."
  value       = azurerm_key_vault.this.id
}

output "key_vault_name" {
  description = "Key Vault name."
  value       = azurerm_key_vault.this.name
}

output "key_vault_uri" {
  description = "Key Vault URI."
  value       = azurerm_key_vault.this.vault_uri
}

output "admin_group_object_id" {
  description = "Object ID of the platform admin group."
  value       = azuread_group.platform_admins.object_id
}

output "admin_group_name" {
  description = "Display name of the platform admin group."
  value       = azuread_group.platform_admins.display_name
}

output "identities" {
  description = "User-assigned identities by short name (id, principal_id, client_id)."
  value = {
    for k, i in azurerm_user_assigned_identity.this : k => {
      id           = i.id
      principal_id = i.principal_id
      client_id    = i.client_id
    }
  }
}

output "tenant_id" {
  description = "Entra tenant ID."
  value       = data.azurerm_client_config.current.tenant_id
}

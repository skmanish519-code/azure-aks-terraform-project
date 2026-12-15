output "resource_group_names" {
  description = "Resource groups by role."
  value       = { for k, rg in azurerm_resource_group.this : k => rg.name }
}

output "hub_vnet_id" {
  description = "Hub VNet ID."
  value       = module.hub_network.vnet_id
}

output "spoke_vnet_ids" {
  description = "Spoke VNet IDs."
  value       = module.spoke_network.vnet_ids
}

output "firewall_private_ip" {
  description = "Hub firewall private IP (null when disabled)."
  value       = module.hub_network.firewall_private_ip
}

output "key_vault_name" {
  description = "Key Vault name (used by kubernetes/overlays/aks)."
  value       = module.security.key_vault_name
}

output "key_vault_uri" {
  description = "Key Vault URI."
  value       = module.security.key_vault_uri
}

output "platform_admin_group" {
  description = "Entra platform admin group."
  value       = module.security.admin_group_name
}

output "aks_cluster_name" {
  description = "AKS cluster name."
  value       = module.aks.cluster_name
}

output "aks_private_fqdn" {
  description = "Private API server FQDN."
  value       = module.aks.private_fqdn
}

output "acr_login_server" {
  description = "ACR login server (image prefix used by kubernetes/overlays/aks)."
  value       = module.aks.acr_login_server
}

output "workload_identity_client_id" {
  description = "Client ID for the azure.workload.identity/client-id annotation in kubernetes/overlays/aks."
  value       = module.security.identities["workload"].client_id
}

output "grafana_endpoint" {
  description = "Managed Grafana URL (null when disabled)."
  value       = module.aks.grafana_endpoint
}

output "web_app_hostname" {
  description = "Web app default hostname."
  value       = module.app_service.web_app_default_hostname
}

output "app_gateway_public_ip" {
  description = "Application Gateway public IP (null when disabled)."
  value       = var.enable_app_gateway ? module.app_gateway[0].public_ip_address : null
}

output "apim_gateway_url" {
  description = "APIM gateway URL (null when disabled)."
  value       = module.integration.apim_gateway_url
}

output "sql_server_fqdn" {
  description = "SQL server FQDN (private)."
  value       = module.data.sql_server_fqdn
}

output "databricks_workspace_url" {
  description = "Databricks workspace URL (null when disabled)."
  value       = module.data.databricks_workspace_url
}

output "jumpbox_vm_name" {
  description = "Jumpbox VM name (connect with az network bastion ssh)."
  value       = module.vm.vm_name
}

output "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID."
  value       = module.monitoring.log_analytics_workspace_id
}

output "get_credentials_command" {
  description = "Run from the jumpbox (private cluster) to fetch kubeconfig with Entra sign-in."
  value       = "az aks get-credentials --resource-group ${azurerm_resource_group.this["aks"].name} --name ${module.aks.cluster_name} && kubelogin convert-kubeconfig -l azurecli"
}

output "resource_group" {
  description = "Resource group name."
  value       = azurerm_resource_group.rg.name
}

output "aks_cluster_name" {
  description = "AKS cluster name."
  value       = azurerm_kubernetes_cluster.aks.name
}

output "acr_login_server" {
  description = "ACR login server, used as the image prefix in kubernetes/deployment.yaml."
  value       = azurerm_container_registry.acr.login_server
}

output "keyvault_uri" {
  description = "Key Vault URI."
  value       = azurerm_key_vault.kv.vault_uri
}

output "oidc_issuer_url" {
  description = "AKS OIDC issuer URL for workload identity federation."
  value       = azurerm_kubernetes_cluster.aks.oidc_issuer_url
}

output "get_credentials_command" {
  description = "Command to fetch kubeconfig for the cluster."
  value       = "az aks get-credentials --resource-group ${azurerm_resource_group.rg.name} --name ${azurerm_kubernetes_cluster.aks.name}"
}

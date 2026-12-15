output "resource_group_names" {
  description = "Resource groups by role."
  value       = module.landing_zone.resource_group_names
}

output "aks_cluster_name" {
  description = "AKS cluster name."
  value       = module.landing_zone.aks_cluster_name
}

output "acr_login_server" {
  description = "ACR login server."
  value       = module.landing_zone.acr_login_server
}

output "workload_identity_client_id" {
  description = "Client ID for kubernetes/overlays/aks."
  value       = module.landing_zone.workload_identity_client_id
}

output "key_vault_name" {
  description = "Key Vault name (used by kubernetes/overlays/aks)."
  value       = module.landing_zone.key_vault_name
}

output "key_vault_uri" {
  description = "Key Vault URI."
  value       = module.landing_zone.key_vault_uri
}

output "web_app_hostname" {
  description = "Web app default hostname."
  value       = module.landing_zone.web_app_hostname
}

output "app_gateway_public_ip" {
  description = "Application Gateway public IP (null when disabled)."
  value       = module.landing_zone.app_gateway_public_ip
}

output "apim_gateway_url" {
  description = "APIM gateway URL (null when disabled)."
  value       = module.landing_zone.apim_gateway_url
}

output "grafana_endpoint" {
  description = "Managed Grafana URL (null when disabled)."
  value       = module.landing_zone.grafana_endpoint
}

output "jumpbox_vm_name" {
  description = "Jumpbox VM name."
  value       = module.landing_zone.jumpbox_vm_name
}

output "get_credentials_command" {
  description = "Run on the jumpbox to reach the private cluster."
  value       = module.landing_zone.get_credentials_command
}

output "cluster_id" {
  description = "AKS cluster ID."
  value       = azurerm_kubernetes_cluster.this.id
}

output "cluster_name" {
  description = "AKS cluster name."
  value       = azurerm_kubernetes_cluster.this.name
}

output "oidc_issuer_url" {
  description = "OIDC issuer URL for workload identity federation."
  value       = azurerm_kubernetes_cluster.this.oidc_issuer_url
}

output "private_fqdn" {
  description = "Private FQDN of the API server."
  value       = azurerm_kubernetes_cluster.this.private_fqdn
}

output "acr_id" {
  description = "Container registry ID."
  value       = azurerm_container_registry.this.id
}

output "acr_login_server" {
  description = "Container registry login server."
  value       = azurerm_container_registry.this.login_server
}

output "prometheus_workspace_id" {
  description = "Azure Monitor workspace (managed Prometheus) ID."
  value       = azurerm_monitor_workspace.prometheus.id
}

output "grafana_endpoint" {
  description = "Azure Managed Grafana URL (null when disabled)."
  value       = var.enable_managed_grafana ? azurerm_dashboard_grafana.this[0].endpoint : null
}

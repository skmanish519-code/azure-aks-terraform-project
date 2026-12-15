output "sql_server_id" {
  description = "SQL server ID."
  value       = azurerm_mssql_server.this.id
}

output "sql_server_fqdn" {
  description = "SQL server FQDN (resolves to the private endpoint inside the network)."
  value       = azurerm_mssql_server.this.fully_qualified_domain_name
}

output "sql_database_id" {
  description = "SQL database ID."
  value       = azurerm_mssql_database.core_banking.id
}

output "storage_account_id" {
  description = "General storage account ID."
  value       = azurerm_storage_account.general.id
}

output "datalake_account_id" {
  description = "ADLS Gen2 account ID."
  value       = azurerm_storage_account.datalake.id
}

output "databricks_workspace_url" {
  description = "Databricks workspace URL (null when disabled)."
  value       = var.enable_databricks ? azurerm_databricks_workspace.this[0].workspace_url : null
}

locals {
  short = replace(var.name_prefix, "-", "")

  storage_private_endpoints = {
    blob     = { account = "storage", subresource = "blob", zone = var.private_dns_zone_ids.blob }
    adls_dfs = { account = "datalake", subresource = "dfs", zone = var.private_dns_zone_ids.dfs }
    adls_blb = { account = "datalake", subresource = "blob", zone = var.private_dns_zone_ids.blob }
  }

  storage_accounts = {
    storage  = azurerm_storage_account.general
    datalake = azurerm_storage_account.datalake
  }
}

# -----------------------------------------------------------------------------
# Azure SQL: Entra-only authentication, no public access, private endpoint
# -----------------------------------------------------------------------------
resource "azurerm_mssql_server" "this" {
  name                          = "sql-${var.name_prefix}-${var.unique_suffix}"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  version                       = "12.0"
  minimum_tls_version           = "1.2"
  public_network_access_enabled = false
  tags                          = var.tags

  azuread_administrator {
    login_username              = var.sql_admin_group_name
    object_id                   = var.sql_admin_group_object_id
    azuread_authentication_only = true
  }

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_mssql_database" "core_banking" {
  name                 = "sqldb-core-banking"
  server_id            = azurerm_mssql_server.this.id
  sku_name             = var.sql_sku_name
  max_size_gb          = var.sql_max_size_gb
  zone_redundant       = var.sql_zone_redundant
  storage_account_type = var.sql_backup_storage_redundancy
  tags                 = var.tags

  short_term_retention_policy {
    retention_days = 7
  }

  long_term_retention_policy {
    weekly_retention  = var.sql_ltr_weekly
    monthly_retention = var.sql_ltr_monthly
  }
}

resource "azurerm_mssql_server_extended_auditing_policy" "this" {
  server_id              = azurerm_mssql_server.this.id
  log_monitoring_enabled = true
}

resource "azurerm_private_endpoint" "sql" {
  name                = "pe-${azurerm_mssql_server.this.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "psc-${azurerm_mssql_server.this.name}"
    private_connection_resource_id = azurerm_mssql_server.this.id
    subresource_names              = ["sqlServer"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.private_dns_zone_ids.sql]
  }
}

# -----------------------------------------------------------------------------
# Storage: general-purpose account and ADLS Gen2 data lake (no shared keys)
# -----------------------------------------------------------------------------
resource "azurerm_storage_account" "general" {
  name                              = "st${local.short}${var.unique_suffix}"
  location                          = var.location
  resource_group_name               = var.resource_group_name
  account_tier                      = "Standard"
  account_replication_type          = var.storage_replication_type
  min_tls_version                   = "TLS1_2"
  https_traffic_only_enabled        = true
  shared_access_key_enabled         = false
  default_to_oauth_authentication   = true
  public_network_access_enabled     = false
  allow_nested_items_to_be_public   = false
  cross_tenant_replication_enabled  = false
  infrastructure_encryption_enabled = true
  local_user_enabled                = false
  tags                              = var.tags

  blob_properties {
    versioning_enabled  = true
    change_feed_enabled = true

    delete_retention_policy {
      days = 14
    }

    container_delete_retention_policy {
      days = 14
    }
  }

  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
  }
}

resource "azurerm_storage_account" "datalake" {
  name                              = "dls${local.short}${var.unique_suffix}"
  location                          = var.location
  resource_group_name               = var.resource_group_name
  account_tier                      = "Standard"
  account_kind                      = "StorageV2"
  account_replication_type          = var.storage_replication_type
  is_hns_enabled                    = true
  min_tls_version                   = "TLS1_2"
  https_traffic_only_enabled        = true
  shared_access_key_enabled         = false
  default_to_oauth_authentication   = true
  public_network_access_enabled     = false
  allow_nested_items_to_be_public   = false
  cross_tenant_replication_enabled  = false
  infrastructure_encryption_enabled = true
  local_user_enabled                = false
  sftp_enabled                      = false
  tags                              = var.tags

  blob_properties {
    delete_retention_policy {
      days = 14
    }

    container_delete_retention_policy {
      days = 14
    }
  }

  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
  }
}

# Containers (ADLS filesystems) are created through the management plane, so the
# pipeline does not need network access to the private-only storage accounts.
resource "azurerm_storage_container" "general" {
  for_each = toset(["statements", "audit-exports"])

  name                  = each.value
  storage_account_id    = azurerm_storage_account.general.id
  container_access_type = "private"
}

resource "azurerm_storage_container" "lake" {
  for_each = toset(["raw", "curated", "analytics"])

  name                  = each.value
  storage_account_id    = azurerm_storage_account.datalake.id
  container_access_type = "private"
}

resource "azurerm_private_endpoint" "storage" {
  for_each = local.storage_private_endpoints

  name                = "pe-${local.storage_accounts[each.value.account].name}-${each.value.subresource}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "psc-${local.storage_accounts[each.value.account].name}-${each.value.subresource}"
    private_connection_resource_id = local.storage_accounts[each.value.account].id
    subresource_names              = [each.value.subresource]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [each.value.zone]
  }
}

resource "azurerm_role_assignment" "lake_admins" {
  scope                = azurerm_storage_account.datalake.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = var.sql_admin_group_object_id
  principal_type       = "Group"
}

# -----------------------------------------------------------------------------
# Optional Azure Databricks (Premium, VNet-injected, no public IPs on clusters)
# -----------------------------------------------------------------------------
resource "azurerm_databricks_workspace" "this" {
  count = var.enable_databricks ? 1 : 0

  name                          = "dbw-${var.name_prefix}-${var.unique_suffix}"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  sku                           = "premium"
  managed_resource_group_name   = "rg-${var.name_prefix}-dbw-managed"
  public_network_access_enabled = true
  tags                          = var.tags

  custom_parameters {
    no_public_ip                                         = true
    virtual_network_id                                   = var.databricks.vnet_id
    public_subnet_name                                   = var.databricks.public_subnet_name
    private_subnet_name                                  = var.databricks.private_subnet_name
    public_subnet_network_security_group_association_id  = var.databricks.public_subnet_nsg_association_id
    private_subnet_network_security_group_association_id = var.databricks.private_subnet_nsg_association_id
  }
}

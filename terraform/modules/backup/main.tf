resource "azurerm_recovery_services_vault" "this" {
  name                          = "rsv-${var.name_prefix}-${var.location_short}"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  sku                           = "Standard"
  storage_mode_type             = var.storage_mode_type
  cross_region_restore_enabled  = var.storage_mode_type == "GeoRedundant"
  public_network_access_enabled = false
  immutability                  = var.immutability
  tags                          = var.tags

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_backup_policy_vm" "daily" {
  name                = "bkpol-${var.name_prefix}-vm-daily"
  resource_group_name = var.resource_group_name
  recovery_vault_name = azurerm_recovery_services_vault.this.name
  timezone            = var.timezone
  policy_type         = "V2"

  instant_restore_retention_days = 7

  backup {
    frequency = "Daily"
    time      = var.backup_time
  }

  retention_daily {
    count = var.daily_retention_count
  }

  retention_weekly {
    count    = var.weekly_retention_count
    weekdays = ["Sunday"]
  }

  retention_monthly {
    count    = var.monthly_retention_count
    weekdays = ["Sunday"]
    weeks    = ["First"]
  }
}

resource "azurerm_backup_protected_vm" "this" {
  for_each = var.protected_vm_ids

  resource_group_name = var.resource_group_name
  recovery_vault_name = azurerm_recovery_services_vault.this.name
  source_vm_id        = each.value
  backup_policy_id    = azurerm_backup_policy_vm.daily.id
}

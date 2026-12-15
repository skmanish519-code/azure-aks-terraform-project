# Prod: zone-redundant and geo-redundant where it matters, private endpoints
# for ACR and Service Bus (Premium), stricter policy, Defender plans on.
# Feature flags still come from variables and default to false; set them to
# true in terraform.tfvars (see terraform.tfvars.example) for a full deployment.
module "landing_zone" {
  source = "../../landing-zone"

  environment           = "prod"
  unique_suffix         = var.unique_suffix
  location              = var.location
  location_display_name = var.location_display_name
  allowed_locations     = ["centralindia", "southindia"]

  hub_address_space        = "10.20.0.0/16"
  app_spoke_address_space  = "10.21.0.0/16"
  data_spoke_address_space = "10.22.0.0/16"

  enable_firewall        = var.enable_firewall
  enable_bastion         = var.enable_bastion
  enable_app_gateway     = var.enable_app_gateway
  enable_apim            = var.enable_apim
  enable_vpn_gateway     = var.enable_vpn_gateway
  enable_databricks      = var.enable_databricks
  enable_managed_grafana = var.enable_managed_grafana
  enable_pim             = var.enable_pim

  create_management_groups                     = var.create_management_groups
  associate_subscription_with_management_group = var.associate_subscription_with_management_group
  public_ip_policy_effect                      = "Deny" # Audit is used automatically while the firewall is off
  required_tag_policy_effect                   = "Deny"
  monthly_budget_amount                        = var.monthly_budget_amount

  admin_group_member_object_ids = var.admin_group_member_object_ids
  alert_email_addresses         = var.alert_email_addresses
  security_contact_email        = var.security_contact_email
  key_vault_soft_delete_days    = 90
  enable_resource_locks         = true
  defender_plans = {
    VirtualMachines = "P1"
    Containers      = null
    KeyVaults       = null
    StorageAccounts = "DefenderForStorageV2"
    SqlServers      = null
    AppServices     = null
    Arm             = null
  }

  log_retention_days = 90
  log_daily_quota_gb = -1

  aks_sku_tier                    = "Standard"
  aks_system_node_vm_size         = "Standard_D4ds_v5"
  aks_system_node_min_count       = 2
  aks_system_node_os_disk_size_gb = 128
  aks_system_node_max_count       = 3
  aks_create_user_node_pool       = true
  aks_user_node_vm_size           = "Standard_D4ds_v5"
  acr_sku                         = "Premium"

  app_service_sku         = "P0v3"
  vm_size                 = "Standard_B2s_v2"
  vm_admin_ssh_public_key = var.vm_admin_ssh_public_key

  servicebus_sku                = "Premium"
  sql_sku_name                  = "GP_S_Gen5_2"
  sql_max_size_gb               = 32
  sql_zone_redundant            = true
  sql_backup_storage_redundancy = "Geo"
  sql_ltr_weekly                = "P4W"
  sql_ltr_monthly               = "P12M"
  storage_replication_type      = "GZRS"
  backup_storage_mode_type      = "GeoRedundant"
  bastion_sku                   = "Standard"
  waf_mode                      = "Prevention"
}

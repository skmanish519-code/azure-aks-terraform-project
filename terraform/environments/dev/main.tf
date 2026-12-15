# Dev: smallest sizes, local redundancy, policies in audit mode where they
# could block experiments. Feature flags come from variables (all false).
module "landing_zone" {
  source = "../../landing-zone"

  environment           = "dev"
  unique_suffix         = var.unique_suffix
  location              = var.location
  location_display_name = var.location_display_name
  allowed_locations     = ["centralindia", "southindia"]

  hub_address_space        = "10.10.0.0/16"
  app_spoke_address_space  = "10.11.0.0/16"
  data_spoke_address_space = "10.12.0.0/16"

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
  public_ip_policy_effect                      = "Audit"
  required_tag_policy_effect                   = "Audit"
  monthly_budget_amount                        = var.monthly_budget_amount

  admin_group_member_object_ids = var.admin_group_member_object_ids
  alert_email_addresses         = var.alert_email_addresses
  security_contact_email        = var.security_contact_email
  key_vault_soft_delete_days    = 7
  defender_plans = {
    KeyVaults = null
    Arm       = null
  }

  log_retention_days = 30
  log_daily_quota_gb = 2

  aks_sku_tier              = "Free"
  aks_system_node_vm_size   = "Standard_D2ds_v5"
  aks_system_node_min_count = 1
  aks_system_node_max_count = 3
  aks_create_user_node_pool = false
  acr_sku                   = "Standard"

  app_service_sku         = "B1"
  vm_size                 = "Standard_B2s_v2"
  vm_admin_ssh_public_key = var.vm_admin_ssh_public_key

  servicebus_sku                = "Standard"
  sql_sku_name                  = "Basic"
  sql_max_size_gb               = 2
  sql_backup_storage_redundancy = "Local"
  storage_replication_type      = "LRS"
  backup_storage_mode_type      = "LocallyRedundant"
  bastion_sku                   = "Basic"
  waf_mode                      = "Detection"
}

# =============================================================================
# Landing zone composition: wires the twelve modules together.
# Each environment (environments/dev, environments/prod) calls this once with
# its own sizes, SKUs and feature flags.
# =============================================================================

locals {
  name_prefix    = "${var.workload}-${var.environment}"
  location_short = lookup(local.region_short_names, var.location, substr(replace(var.location, " ", ""), 0, 4))

  region_short_names = {
    centralindia  = "cin"
    southindia    = "sin"
    westindia     = "win"
    uksouth       = "uks"
    ukwest        = "ukw"
    westeurope    = "weu"
    northeurope   = "neu"
    eastus        = "eus"
    eastus2       = "eus2"
    southeastasia = "sea"
  }

  tags = merge({
    environment         = var.environment
    workload            = var.workload
    owner               = var.owner
    cost_center         = var.cost_center
    data_classification = var.data_classification
    managed_by          = "terraform"
  }, var.extra_tags)

  resource_groups = toset([
    "connectivity", # hub network, firewall, bastion, VPN, application gateway
    "network",      # spoke VNets, NSGs, route tables, private DNS zones
    "security",     # Key Vault, managed identities
    "management",   # Log Analytics, App Insights, action group
    "aks",          # AKS, ACR, managed Prometheus / Grafana
    "app",          # App Service plan, web app, function app
    "compute",      # jumpbox VM
    "integration",  # APIM, Service Bus, Event Grid, Logic App
    "data",         # SQL, storage, ADLS Gen2, Databricks
    "backup",       # Recovery Services vault
  ])

  # ---------------------------------------------------------------------------
  # Address plan
  # ---------------------------------------------------------------------------
  bastion_subnet_prefix = cidrsubnet(var.hub_address_space, 10, 1)

  spokes = {
    app = {
      address_space = var.app_spoke_address_space
      subnets = {
        aks = {
          address_prefix = cidrsubnet(var.app_spoke_address_space, 6, 0) # /22
        }
        appsvc = {
          address_prefix     = cidrsubnet(var.app_spoke_address_space, 8, 4)
          route_via_firewall = false
          service_endpoints  = ["Microsoft.Storage"]
          delegation = {
            name         = "appservice"
            service_name = "Microsoft.Web/serverFarms"
            actions      = ["Microsoft.Network/virtualNetworks/subnets/action"]
          }
        }
        privatelink = {
          address_prefix     = cidrsubnet(var.app_spoke_address_space, 8, 5)
          route_via_firewall = false
        }
        vm = {
          address_prefix = cidrsubnet(var.app_spoke_address_space, 8, 6)
          nsg_rules = [
            {
              name                       = "AllowSshRdpFromBastion"
              priority                   = 100
              direction                  = "Inbound"
              access                     = "Allow"
              protocol                   = "Tcp"
              destination_port_range     = "22"
              source_address_prefix      = local.bastion_subnet_prefix
              destination_address_prefix = "*"
            },
            {
              name                       = "DenySshFromElsewhere"
              priority                   = 200
              direction                  = "Inbound"
              access                     = "Deny"
              protocol                   = "Tcp"
              destination_port_range     = "22"
              source_address_prefix      = "*"
              destination_address_prefix = "*"
            },
          ]
        }
      }
    }

    data = {
      address_space = var.data_spoke_address_space
      subnets = {
        privatelink = {
          address_prefix     = cidrsubnet(var.data_spoke_address_space, 8, 0)
          route_via_firewall = false
        }
        dbw-public = {
          address_prefix     = cidrsubnet(var.data_spoke_address_space, 8, 1)
          route_via_firewall = false
          delegation = {
            name         = "databricks"
            service_name = "Microsoft.Databricks/workspaces"
            actions = [
              "Microsoft.Network/virtualNetworks/subnets/join/action",
              "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
              "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action",
            ]
          }
        }
        dbw-private = {
          address_prefix     = cidrsubnet(var.data_spoke_address_space, 8, 2)
          route_via_firewall = false
          delegation = {
            name         = "databricks"
            service_name = "Microsoft.Databricks/workspaces"
            actions = [
              "Microsoft.Network/virtualNetworks/subnets/join/action",
              "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
              "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action",
            ]
          }
        }
      }
    }
  }

  private_dns_zones = [
    "privatelink.vaultcore.azure.net",
    "privatelink.azurecr.io",
    "privatelink.blob.core.windows.net",
    "privatelink.dfs.core.windows.net",
    "privatelink.database.windows.net",
    "privatelink.azurewebsites.net",
    "privatelink.servicebus.windows.net",
  ]

  dns = module.spoke_network.private_dns_zone_ids
}

resource "azurerm_resource_group" "this" {
  for_each = local.resource_groups

  name     = "rg-${local.name_prefix}-${each.key}-${local.location_short}"
  location = var.location
  tags     = local.tags
}

# -----------------------------------------------------------------------------
# 1. Governance: management groups, policy, budget
# -----------------------------------------------------------------------------
module "governance" {
  source = "../modules/governance"

  name_prefix                = local.name_prefix
  environment                = var.environment
  create_management_groups   = var.create_management_groups
  associate_subscription     = var.associate_subscription_with_management_group
  allowed_locations          = var.allowed_locations
  required_tags              = ["environment", "owner", "cost_center", "data_classification"]
  required_tag_policy_effect = var.required_tag_policy_effect
  # Without the firewall, AKS egress needs a public IP, so the policy only audits.
  public_ip_policy_effect = var.enable_firewall ? var.public_ip_policy_effect : "Audit"
  # The hub is the only place public IPs are expected (firewall, Bastion, VPN, App Gateway).
  policy_excluded_scopes  = [azurerm_resource_group.this["connectivity"].id]
  monthly_budget_amount   = var.monthly_budget_amount
  budget_start_date       = var.budget_start_date
  budget_contact_emails   = var.alert_email_addresses
  budget_action_group_ids = [module.monitoring.action_group_id]
}

# -----------------------------------------------------------------------------
# 2. Monitoring: Log Analytics, App Insights, action group, alerts, diagnostics
# -----------------------------------------------------------------------------
module "monitoring" {
  source = "../modules/monitoring"

  name_prefix              = local.name_prefix
  location                 = var.location
  location_short           = local.location_short
  resource_group_name      = azurerm_resource_group.this["management"].name
  log_retention_days       = var.log_retention_days
  daily_quota_gb           = var.log_daily_quota_gb
  alert_email_addresses    = var.alert_email_addresses
  service_health_locations = ["Global", var.location_display_name]
  tags                     = local.tags

  diagnostic_targets = merge(
    {
      key_vault = { resource_id = module.security.key_vault_id }
      aks = {
        resource_id    = module.aks.cluster_id
        log_categories = ["kube-apiserver", "kube-audit-admin", "kube-controller-manager", "cluster-autoscaler", "guard"]
      }
      acr        = { resource_id = module.aks.acr_id }
      web_app    = { resource_id = module.app_service.web_app_id }
      function   = { resource_id = module.app_service.function_app_id }
      servicebus = { resource_id = module.integration.servicebus_namespace_id }
      eventgrid  = { resource_id = module.integration.eventgrid_topic_id }
      logic_app  = { resource_id = module.integration.logic_app_id }
      sql_db     = { resource_id = module.data.sql_database_id }
      sql_audit = {
        resource_id    = "${module.data.sql_server_id}/databases/master"
        log_categories = ["SQLSecurityAuditEvents"]
        metrics        = false
      }
      storage_blob  = { resource_id = "${module.data.storage_account_id}/blobServices/default" }
      datalake_blob = { resource_id = "${module.data.datalake_account_id}/blobServices/default" }
      backup_vault  = { resource_id = module.backup.vault_id }
    },
    var.enable_firewall ? { firewall = { resource_id = module.hub_network.firewall_id } } : {},
    var.enable_bastion ? { bastion = { resource_id = module.hub_network.bastion_id } } : {},
    var.enable_vpn_gateway ? { vpn_gateway = { resource_id = module.hub_network.vpn_gateway_id } } : {},
    var.enable_app_gateway ? { app_gateway = { resource_id = module.app_gateway[0].id } } : {},
    var.enable_apim ? { apim = { resource_id = module.integration.apim_id } } : {},
  )

  metric_alerts = merge(
    {
      aks-node-cpu = {
        scope            = module.aks.cluster_id
        description      = "AKS node CPU above 80%."
        metric_namespace = "Microsoft.ContainerService/managedClusters"
        metric_name      = "node_cpu_usage_percentage"
        aggregation      = "Average"
        operator         = "GreaterThan"
        threshold        = 80
      }
      kv-availability = {
        scope            = module.security.key_vault_id
        description      = "Key Vault availability below 99%."
        metric_namespace = "Microsoft.KeyVault/vaults"
        metric_name      = "Availability"
        aggregation      = "Average"
        operator         = "LessThan"
        threshold        = 99
        severity         = 1
      }
      webapp-5xx = {
        scope            = module.app_service.web_app_id
        description      = "Web app returning server errors."
        metric_namespace = "Microsoft.Web/sites"
        metric_name      = "Http5xx"
        aggregation      = "Total"
        operator         = "GreaterThan"
        threshold        = 10
      }
      sql-cpu = {
        scope            = module.data.sql_database_id
        description      = "Core banking database CPU above 80%."
        metric_namespace = "Microsoft.Sql/servers/databases"
        metric_name      = "cpu_percent"
        aggregation      = "Average"
        operator         = "GreaterThan"
        threshold        = 80
      }
      sb-deadletter = {
        scope            = module.integration.servicebus_namespace_id
        description      = "Messages are landing in dead-letter queues."
        metric_namespace = "Microsoft.ServiceBus/namespaces"
        metric_name      = "DeadletteredMessages"
        aggregation      = "Average"
        operator         = "GreaterThan"
        threshold        = 0
      }
    },
    var.enable_firewall ? {
      firewall-health = {
        scope            = module.hub_network.firewall_id
        description      = "Azure Firewall health below 90%."
        metric_namespace = "Microsoft.Network/azureFirewalls"
        metric_name      = "FirewallHealth"
        aggregation      = "Average"
        operator         = "LessThan"
        threshold        = 90
        severity         = 1
      }
    } : {},
    var.enable_app_gateway ? {
      appgw-unhealthy-backend = {
        scope            = module.app_gateway[0].id
        description      = "Application Gateway has unhealthy backends."
        metric_namespace = "Microsoft.Network/applicationGateways"
        metric_name      = "UnhealthyHostCount"
        aggregation      = "Average"
        operator         = "GreaterThan"
        threshold        = 0
        severity         = 1
      }
    } : {},
  )
}

# -----------------------------------------------------------------------------
# 3. Hub network: VNet, Azure Firewall + policy, Bastion, optional VPN gateway
# -----------------------------------------------------------------------------
module "hub_network" {
  source = "../modules/hub-network"

  name_prefix          = local.name_prefix
  location             = var.location
  location_short       = local.location_short
  resource_group_name  = azurerm_resource_group.this["connectivity"].name
  address_space        = var.hub_address_space
  spoke_address_spaces = [var.app_spoke_address_space, var.data_spoke_address_space]
  availability_zones   = var.availability_zones
  enable_firewall      = var.enable_firewall
  enable_bastion       = var.enable_bastion
  bastion_sku          = var.bastion_sku
  enable_vpn_gateway   = var.enable_vpn_gateway
  tags                 = local.tags
}

# -----------------------------------------------------------------------------
# 4. Spoke networks: VNets, subnets, NSGs, peering, UDR via firewall, private DNS
# -----------------------------------------------------------------------------
module "spoke_network" {
  source = "../modules/spoke-network"

  name_prefix             = local.name_prefix
  location                = var.location
  location_short          = local.location_short
  resource_group_name     = azurerm_resource_group.this["network"].name
  spokes                  = local.spokes
  hub_vnet_id             = module.hub_network.vnet_id
  hub_vnet_name           = module.hub_network.vnet_name
  hub_resource_group_name = module.hub_network.resource_group_name
  hub_gateway_id          = module.hub_network.vpn_gateway_id
  route_via_firewall      = var.enable_firewall
  firewall_private_ip     = module.hub_network.firewall_private_ip
  private_dns_zones       = local.private_dns_zones
  tags                    = local.tags
}

# -----------------------------------------------------------------------------
# 5. Security: Key Vault, managed identities, Defender for Cloud, Entra group
# -----------------------------------------------------------------------------
module "security" {
  source = "../modules/security"

  name_prefix                   = local.name_prefix
  environment                   = var.environment
  unique_suffix                 = var.unique_suffix
  location                      = var.location
  location_short                = local.location_short
  resource_group_name           = azurerm_resource_group.this["security"].name
  admin_group_member_object_ids = var.admin_group_member_object_ids
  enable_pim                    = var.enable_pim
  managed_identities            = ["aks", "workload"]
  key_vault_soft_delete_days    = var.key_vault_soft_delete_days
  private_endpoint_subnet_id    = module.spoke_network.subnet_ids["app-privatelink"]
  key_vault_private_dns_zone_id = local.dns["privatelink.vaultcore.azure.net"]
  defender_plans                = var.defender_plans
  security_contact_email        = var.security_contact_email
  tags                          = local.tags
}

# -----------------------------------------------------------------------------
# 6. AKS: private cluster, ACR (AcrPull), managed Prometheus / Grafana
# -----------------------------------------------------------------------------
module "aks" {
  source = "../modules/aks"

  name_prefix                 = local.name_prefix
  unique_suffix               = var.unique_suffix
  location                    = var.location
  location_short              = local.location_short
  resource_group_name         = azurerm_resource_group.this["aks"].name
  availability_zones          = var.availability_zones
  tenant_id                   = module.security.tenant_id
  nodes_subnet_id             = module.spoke_network.subnet_ids["app-aks"]
  network_resource_group_id   = azurerm_resource_group.this["network"].id
  outbound_type               = var.enable_firewall ? "userDefinedRouting" : "loadBalancer"
  cluster_identity            = module.security.identities["aks"]
  workload_identity           = merge(module.security.identities["workload"], { resource_group_name = azurerm_resource_group.this["security"].name })
  admin_group_object_id       = module.security.admin_group_object_id
  kubernetes_version          = var.kubernetes_version
  sku_tier                    = var.aks_sku_tier
  system_node_vm_size         = var.aks_system_node_vm_size
  system_node_min_count       = var.aks_system_node_min_count
  system_node_max_count       = var.aks_system_node_max_count
  system_node_os_disk_size_gb = var.aks_system_node_os_disk_size_gb
  create_user_node_pool       = var.aks_create_user_node_pool
  user_node_vm_size           = var.aks_user_node_vm_size
  acr_sku                     = var.acr_sku
  private_endpoint_subnet_id  = module.spoke_network.subnet_ids["app-privatelink"]
  acr_private_dns_zone_id     = local.dns["privatelink.azurecr.io"]
  key_vault_id                = module.security.key_vault_id
  log_analytics_workspace_id  = module.monitoring.log_analytics_workspace_id
  enable_defender             = contains(keys(var.defender_plans), "Containers")
  enable_managed_grafana      = var.enable_managed_grafana
  action_group_id             = module.monitoring.action_group_id
  tags                        = local.tags
}

# -----------------------------------------------------------------------------
# 7. App Service: Linux web app + Function App with VNet integration
# -----------------------------------------------------------------------------
module "app_service" {
  source = "../modules/app-service"

  name_prefix                    = local.name_prefix
  unique_suffix                  = var.unique_suffix
  location                       = var.location
  location_short                 = local.location_short
  resource_group_name            = azurerm_resource_group.this["app"].name
  sku_name                       = var.app_service_sku
  integration_subnet_id          = module.spoke_network.subnet_ids["app-appsvc"]
  private_endpoint_subnet_id     = module.spoke_network.subnet_ids["app-privatelink"]
  web_app_private_dns_zone_id    = local.dns["privatelink.azurewebsites.net"]
  public_network_access_enabled  = !var.enable_app_gateway
  app_insights_connection_string = module.monitoring.app_insights_connection_string
  key_vault_id                   = module.security.key_vault_id
  tags                           = local.tags
}

# -----------------------------------------------------------------------------
# 8. VM: Linux jumpbox reached through Bastion
# -----------------------------------------------------------------------------
module "vm" {
  source = "../modules/vm"

  name_prefix           = local.name_prefix
  name                  = "jump"
  location              = var.location
  location_short        = local.location_short
  resource_group_name   = azurerm_resource_group.this["compute"].name
  subnet_id             = module.spoke_network.subnet_ids["app-vm"]
  size                  = var.vm_size
  admin_ssh_public_key  = var.vm_admin_ssh_public_key
  admin_group_object_id = module.security.admin_group_object_id
  tags                  = local.tags
}

# -----------------------------------------------------------------------------
# 9. Application Gateway WAF v2 in front of the web app (optional)
# -----------------------------------------------------------------------------
module "app_gateway" {
  source = "../modules/app-gateway"
  count  = var.enable_app_gateway ? 1 : 0

  name_prefix         = local.name_prefix
  location            = var.location
  location_short      = local.location_short
  resource_group_name = azurerm_resource_group.this["connectivity"].name
  subnet_id           = module.hub_network.app_gateway_subnet_id
  availability_zones  = var.availability_zones
  backend_fqdns       = [module.app_service.web_app_default_hostname]
  waf_mode            = var.waf_mode
  tags                = local.tags
}

# -----------------------------------------------------------------------------
# 10. Integration: APIM (optional), Service Bus, Event Grid, Logic App
# -----------------------------------------------------------------------------
module "integration" {
  source = "../modules/integration"

  name_prefix                    = local.name_prefix
  unique_suffix                  = var.unique_suffix
  location                       = var.location
  resource_group_name            = azurerm_resource_group.this["integration"].name
  enable_apim                    = var.enable_apim
  apim_publisher_name            = var.apim_publisher_name
  apim_publisher_email           = var.apim_publisher_email
  apim_backend_url               = "https://${module.app_service.web_app_default_hostname}"
  servicebus_sku                 = var.servicebus_sku
  private_endpoint_subnet_id     = module.spoke_network.subnet_ids["app-privatelink"]
  servicebus_private_dns_zone_id = local.dns["privatelink.servicebus.windows.net"]
  tags                           = local.tags
}

# -----------------------------------------------------------------------------
# 11. Data: Azure SQL, Storage, ADLS Gen2 (private endpoints), optional Databricks
# -----------------------------------------------------------------------------
module "data" {
  source = "../modules/data"

  name_prefix                = local.name_prefix
  unique_suffix              = var.unique_suffix
  location                   = var.location
  resource_group_name        = azurerm_resource_group.this["data"].name
  private_endpoint_subnet_id = module.spoke_network.subnet_ids["data-privatelink"]
  private_dns_zone_ids = {
    sql  = local.dns["privatelink.database.windows.net"]
    blob = local.dns["privatelink.blob.core.windows.net"]
    dfs  = local.dns["privatelink.dfs.core.windows.net"]
  }
  sql_admin_group_name          = module.security.admin_group_name
  sql_admin_group_object_id     = module.security.admin_group_object_id
  sql_sku_name                  = var.sql_sku_name
  sql_max_size_gb               = var.sql_max_size_gb
  sql_zone_redundant            = var.sql_zone_redundant
  sql_backup_storage_redundancy = var.sql_backup_storage_redundancy
  sql_ltr_weekly                = var.sql_ltr_weekly
  sql_ltr_monthly               = var.sql_ltr_monthly
  storage_replication_type      = var.storage_replication_type
  enable_databricks             = var.enable_databricks
  databricks = {
    vnet_id                           = module.spoke_network.vnet_ids["data"]
    public_subnet_name                = module.spoke_network.subnet_names["data-dbw-public"]
    private_subnet_name               = module.spoke_network.subnet_names["data-dbw-private"]
    public_subnet_nsg_association_id  = module.spoke_network.nsg_association_ids["data-dbw-public"]
    private_subnet_nsg_association_id = module.spoke_network.nsg_association_ids["data-dbw-private"]
  }
  tags = local.tags
}

# -----------------------------------------------------------------------------
# 12. Backup: Recovery Services vault, daily VM policy
# -----------------------------------------------------------------------------
module "backup" {
  source = "../modules/backup"

  name_prefix         = local.name_prefix
  location            = var.location
  location_short      = local.location_short
  resource_group_name = azurerm_resource_group.this["backup"].name
  storage_mode_type   = var.backup_storage_mode_type
  protected_vm_ids    = { jump = module.vm.vm_id }
  tags                = local.tags
}

# -----------------------------------------------------------------------------
# Delete locks on the resource groups that hold data and keys (prod)
# -----------------------------------------------------------------------------
resource "azurerm_management_lock" "protect" {
  for_each = var.enable_resource_locks ? toset(["security", "data", "backup"]) : toset([])

  name       = "lock-cannot-delete"
  scope      = azurerm_resource_group.this[each.key].id
  lock_level = "CanNotDelete"
  notes      = "Protects keys, data and backups. Remove the lock deliberately before any teardown."

  depends_on = [module.security, module.data, module.backup]
}

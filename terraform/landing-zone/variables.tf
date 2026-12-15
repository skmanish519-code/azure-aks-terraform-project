# ---------------------------------------------------------------------------
# Identity of the deployment
# ---------------------------------------------------------------------------
variable "environment" {
  description = "Environment name."
  type        = string

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be dev, test or prod."
  }
}

variable "workload" {
  description = "Short workload name used in resource names (2 to 6 lowercase letters or digits)."
  type        = string
  default     = "bank"

  validation {
    condition     = can(regex("^[a-z0-9]{2,6}$", var.workload))
    error_message = "workload must be 2 to 6 lowercase letters or digits."
  }
}

variable "unique_suffix" {
  description = "3 to 6 lowercase letters or digits appended to globally unique names (Key Vault, ACR, storage, SQL, web apps)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,6}$", var.unique_suffix))
    error_message = "unique_suffix must be 3 to 6 lowercase letters or digits."
  }
}

variable "location" {
  description = "Azure region (programmatic name, for example centralindia)."
  type        = string
  default     = "centralindia"
}

variable "location_display_name" {
  description = "Region display name used by the Service Health alert, for example Central India."
  type        = string
  default     = "Central India"
}

variable "allowed_locations" {
  description = "Regions permitted by Azure Policy."
  type        = list(string)
  default     = ["centralindia", "southindia"]
}

variable "availability_zones" {
  description = "Availability zones for zonal resources. Empty list for none."
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "owner" {
  description = "Owner tag value."
  type        = string
  default     = "platform-team"
}

variable "cost_center" {
  description = "Cost center tag value."
  type        = string
  default     = "cc-0000"
}

variable "data_classification" {
  description = "Data classification tag value."
  type        = string
  default     = "confidential"
}

variable "extra_tags" {
  description = "Additional tags merged into the defaults."
  type        = map(string)
  default     = {}
}

# ---------------------------------------------------------------------------
# Feature flags for the expensive resources (all off by default)
# ---------------------------------------------------------------------------
variable "enable_firewall" {
  description = "Azure Firewall Standard in the hub; spokes then route egress through it."
  type        = bool
  default     = false
}

variable "enable_bastion" {
  description = "Azure Bastion in the hub."
  type        = bool
  default     = false
}

variable "enable_app_gateway" {
  description = "Application Gateway WAF v2 in front of the web app."
  type        = bool
  default     = false
}

variable "enable_apim" {
  description = "API Management Developer tier."
  type        = bool
  default     = false
}

variable "enable_vpn_gateway" {
  description = "Route-based VPN gateway in the hub."
  type        = bool
  default     = false
}

variable "enable_databricks" {
  description = "Premium Azure Databricks workspace in the data spoke."
  type        = bool
  default     = false
}

variable "enable_managed_grafana" {
  description = "Azure Managed Grafana on top of managed Prometheus."
  type        = bool
  default     = false
}

variable "enable_pim" {
  description = "PIM-eligible Contributor for the admin group (needs Entra ID P2)."
  type        = bool
  default     = false
}

# ---------------------------------------------------------------------------
# Governance
# ---------------------------------------------------------------------------
variable "create_management_groups" {
  description = "Create the management group hierarchy."
  type        = bool
  default     = true
}

variable "associate_subscription_with_management_group" {
  description = "Move the subscription under the corp management group and assign policy there."
  type        = bool
  default     = false
}

variable "public_ip_policy_effect" {
  description = "Deny-public-IP effect when the firewall is enabled (always Audit without it)."
  type        = string
  default     = "Deny"
}

variable "required_tag_policy_effect" {
  description = "Effect of the required-tags policy."
  type        = string
  default     = "Audit"
}

variable "monthly_budget_amount" {
  description = "Monthly budget for the subscription."
  type        = number
  default     = 300
}

variable "budget_start_date" {
  description = "Budget start (first of a month, RFC3339)."
  type        = string
  default     = "2027-01-01T00:00:00Z"
}

# ---------------------------------------------------------------------------
# Network
# ---------------------------------------------------------------------------
variable "hub_address_space" {
  description = "Hub VNet CIDR (/16)."
  type        = string
}

variable "app_spoke_address_space" {
  description = "Application spoke CIDR (/16)."
  type        = string
}

variable "data_spoke_address_space" {
  description = "Data spoke CIDR (/16)."
  type        = string
}

variable "bastion_sku" {
  description = "Bastion SKU (Basic or Standard)."
  type        = string
  default     = "Basic"
}

variable "waf_mode" {
  description = "WAF mode (Detection or Prevention)."
  type        = string
  default     = "Prevention"
}

# ---------------------------------------------------------------------------
# Security and monitoring
# ---------------------------------------------------------------------------
variable "admin_group_member_object_ids" {
  description = "Entra object IDs added to the platform admin group."
  type        = list(string)
  default     = []
}

variable "key_vault_soft_delete_days" {
  description = "Days a deleted Key Vault is retained (purge protection is always on)."
  type        = number
  default     = 90
}

variable "defender_plans" {
  description = "Defender for Cloud plans (resource type => sub-plan or null)."
  type        = map(string)
  default = {
    KeyVaults = null
    Arm       = null
  }
}

variable "security_contact_email" {
  description = "Defender for Cloud alert contact (null to skip)."
  type        = string
  default     = null
}

variable "alert_email_addresses" {
  description = "Emails for the platform action group and budget."
  type        = list(string)
  default     = []
}

variable "log_retention_days" {
  description = "Log Analytics retention in days."
  type        = number
  default     = 30
}

variable "log_daily_quota_gb" {
  description = "Log Analytics daily cap in GB (-1 for none)."
  type        = number
  default     = -1
}

# ---------------------------------------------------------------------------
# Workload sizing
# ---------------------------------------------------------------------------
variable "kubernetes_version" {
  description = "AKS version (null for the current default)."
  type        = string
  default     = null
}

variable "aks_sku_tier" {
  description = "AKS tier (Free or Standard)."
  type        = string
  default     = "Free"
}

variable "aks_system_node_vm_size" {
  description = "System node pool VM size."
  type        = string
  default     = "Standard_D2ds_v5"
}

variable "aks_system_node_os_disk_size_gb" {
  description = "System pool ephemeral OS disk size (must fit the VM temp disk)."
  type        = number
  default     = 64
}

variable "aks_system_node_min_count" {
  description = "System pool minimum nodes."
  type        = number
  default     = 1
}

variable "aks_system_node_max_count" {
  description = "System pool maximum nodes."
  type        = number
  default     = 3
}

variable "aks_create_user_node_pool" {
  description = "Add a separate user node pool."
  type        = bool
  default     = false
}

variable "aks_user_node_vm_size" {
  description = "User node pool VM size."
  type        = string
  default     = "Standard_D4ds_v5"
}

variable "acr_sku" {
  description = "ACR SKU (Premium adds a private endpoint)."
  type        = string
  default     = "Standard"
}

variable "app_service_sku" {
  description = "App Service plan SKU."
  type        = string
  default     = "B1"
}

variable "vm_size" {
  description = "Jumpbox VM size."
  type        = string
  default     = "Standard_B2s_v2"
}

variable "vm_admin_ssh_public_key" {
  description = "SSH public key for the jumpbox break-glass user."
  type        = string
}

variable "apim_publisher_name" {
  description = "APIM publisher name."
  type        = string
  default     = "Demo Bank Platform Team"
}

variable "apim_publisher_email" {
  description = "APIM publisher email."
  type        = string
  default     = "platform-team@example.com"
}

variable "servicebus_sku" {
  description = "Service Bus SKU (Premium adds a private endpoint)."
  type        = string
  default     = "Standard"
}

variable "sql_sku_name" {
  description = "SQL database SKU."
  type        = string
  default     = "Basic"
}

variable "sql_max_size_gb" {
  description = "SQL database max size in GB."
  type        = number
  default     = 2
}

variable "sql_zone_redundant" {
  description = "Zone-redundant SQL database."
  type        = bool
  default     = false
}

variable "sql_backup_storage_redundancy" {
  description = "SQL backup redundancy (Local, Zone, Geo)."
  type        = string
  default     = "Local"
}

variable "sql_ltr_weekly" {
  description = "SQL weekly long-term retention (ISO 8601)."
  type        = string
  default     = "PT0S"
}

variable "sql_ltr_monthly" {
  description = "SQL monthly long-term retention (ISO 8601)."
  type        = string
  default     = "PT0S"
}

variable "storage_replication_type" {
  description = "Storage replication (LRS, ZRS, GRS, GZRS)."
  type        = string
  default     = "LRS"
}

variable "backup_storage_mode_type" {
  description = "Recovery Services vault redundancy."
  type        = string
  default     = "LocallyRedundant"
}

variable "enable_resource_locks" {
  description = "Add CanNotDelete locks to the security, data and backup resource groups."
  type        = bool
  default     = false
}

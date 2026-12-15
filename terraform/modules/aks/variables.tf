variable "name_prefix" {
  description = "Short prefix used in resource names, for example bank-dev."
  type        = string
}

variable "unique_suffix" {
  description = "Short lowercase suffix that makes global names unique."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "location_short" {
  description = "Short region code used in names, for example cin."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for the cluster, registry and monitoring workspace."
  type        = string
}

variable "availability_zones" {
  description = "Availability zones for node pools. Empty list for no zones."
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "tenant_id" {
  description = "Entra tenant ID."
  type        = string
}

variable "nodes_subnet_id" {
  description = "Subnet for AKS nodes."
  type        = string
}

variable "network_resource_group_id" {
  description = "ID of the resource group holding the spoke VNet and route table (the cluster identity gets Network Contributor there)."
  type        = string
}

variable "outbound_type" {
  description = "loadBalancer, or userDefinedRouting when egress goes through the hub firewall."
  type        = string
  default     = "loadBalancer"

  validation {
    condition     = contains(["loadBalancer", "userDefinedRouting"], var.outbound_type)
    error_message = "outbound_type must be loadBalancer or userDefinedRouting."
  }
}

variable "cluster_identity" {
  description = "User-assigned identity for the AKS control plane."
  type = object({
    id           = string
    principal_id = string
  })
}

variable "workload_identity" {
  description = "User-assigned identity federated with the app's Kubernetes service account."
  type = object({
    id                  = string
    principal_id        = string
    resource_group_name = string
  })
}

variable "workload_namespace" {
  description = "Namespace of the sample app's service account."
  type        = string
  default     = "default"
}

variable "workload_service_account" {
  description = "Name of the sample app's service account."
  type        = string
  default     = "devops-app"
}

variable "admin_group_object_id" {
  description = "Entra group that gets cluster admin (Azure RBAC)."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version. Null uses the AKS default."
  type        = string
  default     = null
}

variable "sku_tier" {
  description = "AKS tier: Free (dev) or Standard (uptime SLA)."
  type        = string
  default     = "Free"
}

variable "system_node_vm_size" {
  description = "VM size of the system node pool. Needs a local temp disk (the 'd' sizes) for ephemeral OS disks."
  type        = string
  default     = "Standard_D2ds_v5"
}

variable "system_node_os_disk_size_gb" {
  description = "Ephemeral OS disk size; must fit in the VM's temp disk (75 GB on D2ds_v5)."
  type        = number
  default     = 64
}

variable "system_node_min_count" {
  description = "Minimum system nodes (cluster autoscaler)."
  type        = number
  default     = 1
}

variable "system_node_max_count" {
  description = "Maximum system nodes (cluster autoscaler)."
  type        = number
  default     = 3
}

variable "create_user_node_pool" {
  description = "Add a separate autoscaling user node pool and keep the system pool for critical add-ons only."
  type        = bool
  default     = false
}

variable "user_node_vm_size" {
  description = "VM size of the user node pool."
  type        = string
  default     = "Standard_D4ds_v5"
}

variable "user_node_os_disk_size_gb" {
  description = "Ephemeral OS disk size for the user pool (150 GB temp disk on D4ds_v5)."
  type        = number
  default     = 128
}

variable "user_node_min_count" {
  description = "Minimum user nodes."
  type        = number
  default     = 1
}

variable "user_node_max_count" {
  description = "Maximum user nodes."
  type        = number
  default     = 5
}

variable "acr_sku" {
  description = "ACR SKU. Premium adds a private endpoint, zone redundancy and retention."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.acr_sku)
    error_message = "acr_sku must be Basic, Standard or Premium."
  }
}

variable "private_endpoint_subnet_id" {
  description = "Subnet for the ACR private endpoint (Premium only)."
  type        = string
}

variable "acr_private_dns_zone_id" {
  description = "ID of the privatelink.azurecr.io zone."
  type        = string
}

variable "key_vault_id" {
  description = "Key Vault the CSI driver and workload identity read secrets from."
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace for Container Insights and Defender."
  type        = string
}

variable "enable_defender" {
  description = "Enable the Defender for Containers sensor (needs the Containers plan)."
  type        = bool
  default     = false
}

variable "enable_managed_grafana" {
  description = "Deploy Azure Managed Grafana connected to managed Prometheus."
  type        = bool
  default     = false
}

variable "grafana_major_version" {
  description = "Azure Managed Grafana major version."
  type        = number
  default     = 11
}

variable "action_group_id" {
  description = "Action group for Prometheus alert rules."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

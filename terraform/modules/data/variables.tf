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

variable "resource_group_name" {
  description = "Resource group for data services."
  type        = string
}

variable "private_endpoint_subnet_id" {
  description = "Subnet for data private endpoints."
  type        = string
}

variable "private_dns_zone_ids" {
  description = "Private DNS zone IDs for sql, blob and dfs."
  type = object({
    sql  = string
    blob = string
    dfs  = string
  })
}

variable "sql_admin_group_name" {
  description = "Display name of the Entra group that administers SQL."
  type        = string
}

variable "sql_admin_group_object_id" {
  description = "Object ID of the Entra group that administers SQL."
  type        = string
}

variable "sql_sku_name" {
  description = "SQL database SKU, for example Basic (dev) or GP_S_Gen5_2 (prod serverless)."
  type        = string
  default     = "Basic"
}

variable "sql_max_size_gb" {
  description = "Maximum database size in GB."
  type        = number
  default     = 2
}

variable "sql_zone_redundant" {
  description = "Zone-redundant database (not available on Basic)."
  type        = bool
  default     = false
}

variable "sql_backup_storage_redundancy" {
  description = "Backup storage redundancy: Local, Zone or Geo."
  type        = string
  default     = "Local"
}

variable "sql_ltr_weekly" {
  description = "Long-term retention for weekly backups (ISO 8601, PT0S disables)."
  type        = string
  default     = "PT0S"
}

variable "sql_ltr_monthly" {
  description = "Long-term retention for monthly backups (ISO 8601, PT0S disables)."
  type        = string
  default     = "PT0S"
}

variable "storage_replication_type" {
  description = "Replication for the storage accounts: LRS, ZRS, GRS or GZRS."
  type        = string
  default     = "LRS"
}

variable "enable_databricks" {
  description = "Deploy a Premium Azure Databricks workspace into the data spoke."
  type        = bool
  default     = false
}

variable "databricks" {
  description = "VNet injection settings for Databricks (used when enable_databricks is true)."
  type = object({
    vnet_id                           = string
    public_subnet_name                = string
    private_subnet_name               = string
    public_subnet_nsg_association_id  = string
    private_subnet_nsg_association_id = string
  })
  default = null
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

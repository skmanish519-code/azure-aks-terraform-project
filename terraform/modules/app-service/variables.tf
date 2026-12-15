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
  description = "Resource group for the app tier."
  type        = string
}

variable "sku_name" {
  description = "App Service plan SKU (B1 or higher supports VNet integration and private endpoints)."
  type        = string
  default     = "B1"
}

variable "integration_subnet_id" {
  description = "Subnet delegated to Microsoft.Web/serverFarms for outbound VNet integration."
  type        = string
}

variable "private_endpoint_subnet_id" {
  description = "Subnet for the web app private endpoint."
  type        = string
}

variable "web_app_private_dns_zone_id" {
  description = "ID of the privatelink.azurewebsites.net zone."
  type        = string
}

variable "public_network_access_enabled" {
  description = "Allow public access to the web app. Turn off when the Application Gateway fronts it."
  type        = bool
  default     = true
}

variable "app_insights_connection_string" {
  description = "Application Insights connection string."
  type        = string
  sensitive   = true
}

variable "key_vault_id" {
  description = "Key Vault the apps read secrets from."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

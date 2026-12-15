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
  description = "Resource group for integration services."
  type        = string
}

variable "enable_apim" {
  description = "Deploy API Management (Developer tier)."
  type        = bool
  default     = false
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

variable "apim_backend_url" {
  description = "Backend URL for the sample Accounts API."
  type        = string
  default     = null
}

variable "servicebus_sku" {
  description = "Service Bus SKU. Premium adds a private endpoint and disables public access."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.servicebus_sku)
    error_message = "servicebus_sku must be Basic, Standard or Premium."
  }
}

variable "private_endpoint_subnet_id" {
  description = "Subnet for private endpoints (used with Premium Service Bus)."
  type        = string
}

variable "servicebus_private_dns_zone_id" {
  description = "ID of the privatelink.servicebus.windows.net zone."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

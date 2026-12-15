variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "Central India"
}

variable "resource_group_name" {
  description = "Name of the resource group."
  type        = string
  default     = "devops-aks-rg"
}

variable "vnet_address_space" {
  description = "Address space of the virtual network."
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "aks_subnet_prefix" {
  description = "Address prefix of the AKS node subnet."
  type        = list(string)
  default     = ["10.0.1.0/24"]
}

variable "acr_name" {
  description = "Globally unique name of the Azure Container Registry (5-50 alphanumeric characters)."
  type        = string
  default     = "devopsacr12345"

  validation {
    condition     = can(regex("^[a-zA-Z0-9]{5,50}$", var.acr_name))
    error_message = "acr_name must be 5-50 alphanumeric characters."
  }
}

variable "keyvault_name" {
  description = "Globally unique name of the Key Vault (3-24 characters)."
  type        = string
  default     = "devops-keyvault-12345"

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9-]{1,22}[a-zA-Z0-9]$", var.keyvault_name))
    error_message = "keyvault_name must be 3-24 characters, start with a letter and use only letters, digits and hyphens."
  }
}

variable "kubernetes_version" {
  description = "AKS Kubernetes version. Leave null to use the current default."
  type        = string
  default     = null
}

variable "node_vm_size" {
  description = "VM size for the AKS system node pool."
  type        = string
  default     = "Standard_DS2_v2"
}

variable "node_min_count" {
  description = "Minimum node count for the cluster autoscaler."
  type        = number
  default     = 1
}

variable "node_max_count" {
  description = "Maximum node count for the cluster autoscaler."
  type        = number
  default     = 3
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default = {
    project    = "azure-aks-terraform-project"
    managed_by = "terraform"
  }
}

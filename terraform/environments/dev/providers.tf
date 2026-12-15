# Authentication comes from the environment:
#   local:  az login, then export ARM_SUBSCRIPTION_ID
#   CI/CD:  ARM_USE_OIDC=true, ARM_CLIENT_ID, ARM_TENANT_ID, ARM_SUBSCRIPTION_ID (no secrets)
provider "azurerm" {
  storage_use_azuread = true

  features {
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }

    resource_group {
      # Dev is torn down often; Azure-created extras must not block destroy.
      prevent_deletion_if_contains_resources = false
    }
  }
}

provider "azuread" {}

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }

  # Remote state in Azure Storage. Keep the real values out of Git:
  #   cp backend.example.hcl backend.hcl   # fill in your storage account
  #   terraform init -backend-config=backend.hcl
  # For a quick local try-out, run `terraform init -backend=false` instead.
  backend "azurerm" {}
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy = false
    }
  }
}

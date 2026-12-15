# Remote state in Azure Storage with blob-lease state locking.
# Settings come from backend.hcl (gitignored) or -backend-config flags in CI:
#   cp backend.hcl.example backend.hcl
#   terraform init -backend-config=backend.hcl
# For a local syntax check without Azure, run: terraform init -backend=false
terraform {
  backend "azurerm" {
    use_azuread_auth = true
  }
}

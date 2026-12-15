# Copy to backend.hcl (gitignored) and fill in your own values.
resource_group_name  = "rg-tfstate"
storage_account_name = "sttfstate<unique>"
container_name       = "tfstate"
key                  = "aks-demo.terraform.tfstate"
use_azuread_auth     = true

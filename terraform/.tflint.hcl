config {
  call_module_type = "local"
}

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

plugin "azurerm" {
  enabled = true
  version = "0.33.0"
  source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
}

rule "terraform_documented_variables" {
  enabled = true
}

rule "terraform_documented_outputs" {
  enabled = true
}

rule "terraform_naming_convention" {
  enabled = true
}

# Terraform cannot make prevent_destroy conditional, and this demo must be
# destroyable. Data is protected instead by CanNotDelete resource locks in prod
# (enable_resource_locks), Key Vault purge protection, storage soft delete and
# Recovery Services soft delete.
rule "azurerm_resources_missing_prevent_destroy" {
  enabled = false
}

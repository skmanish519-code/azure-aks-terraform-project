data "azurerm_client_config" "current" {}
data "azuread_client_config" "current" {}
data "azurerm_subscription" "current" {}

# -----------------------------------------------------------------------------
# Entra ID: platform admin group
# Used as AKS cluster admin, SQL Entra admin, Key Vault administrator and
# VM admin login. Members get access through the group, never directly.
# -----------------------------------------------------------------------------
resource "azuread_group" "platform_admins" {
  display_name            = "grp-${var.name_prefix}-platform-admins"
  description             = "Platform administrators for the ${var.environment} banking landing zone."
  security_enabled        = true
  prevent_duplicate_names = true
  owners                  = [data.azuread_client_config.current.object_id]
  members                 = var.admin_group_member_object_ids
}

# Optional just-in-time access: group members must activate Contributor through PIM.
# Requires Microsoft Entra ID P2 (or Governance) licences in the tenant.
data "azurerm_role_definition" "contributor" {
  name = "Contributor"
}

resource "azurerm_pim_eligible_role_assignment" "platform_admins_contributor" {
  count = var.enable_pim ? 1 : 0

  scope              = data.azurerm_subscription.current.id
  role_definition_id = "${data.azurerm_subscription.current.id}${data.azurerm_role_definition.contributor.id}"
  principal_id       = azuread_group.platform_admins.object_id
  justification      = "Eligible (not standing) Contributor for platform administrators."

  schedule {
    expiration {
      duration_days = var.pim_eligibility_days
    }
  }
}

# -----------------------------------------------------------------------------
# User-assigned managed identities
# -----------------------------------------------------------------------------
resource "azurerm_user_assigned_identity" "this" {
  for_each = toset(var.managed_identities)

  name                = "id-${var.name_prefix}-${each.key}-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# -----------------------------------------------------------------------------
# Key Vault: RBAC authorisation, purge protection, private endpoint only
# -----------------------------------------------------------------------------
resource "azurerm_key_vault" "this" {
  name                          = "kv-${var.name_prefix}-${var.unique_suffix}"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = "premium"
  rbac_authorization_enabled    = true
  purge_protection_enabled      = true
  soft_delete_retention_days    = var.key_vault_soft_delete_days
  public_network_access_enabled = false
  tags                          = var.tags

  network_acls {
    default_action = "Deny"
    bypass         = "AzureServices"
  }
}

resource "azurerm_private_endpoint" "key_vault" {
  name                = "pe-${azurerm_key_vault.this.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "psc-${azurerm_key_vault.this.name}"
    private_connection_resource_id = azurerm_key_vault.this.id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.key_vault_private_dns_zone_id]
  }
}

resource "azurerm_role_assignment" "kv_admins" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Administrator"
  principal_id         = azuread_group.platform_admins.object_id
  principal_type       = "Group"
}

# -----------------------------------------------------------------------------
# Microsoft Defender for Cloud
# -----------------------------------------------------------------------------
resource "azurerm_security_center_subscription_pricing" "this" {
  for_each = var.defender_plans

  tier          = "Standard"
  resource_type = each.key
  subplan       = each.value
}

resource "azurerm_security_center_contact" "this" {
  count = var.security_contact_email == null ? 0 : 1

  name                = "default"
  email               = var.security_contact_email
  alert_notifications = true
  alerts_to_admins    = true
}

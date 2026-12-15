data "azurerm_subscription" "current" {}

locals {
  mg_prefix = "mg-${var.name_prefix}"

  # Built-in policy definitions (IDs are stable across all Azure tenants).
  builtin_allowed_locations    = "/providers/Microsoft.Authorization/policyDefinitions/e56962a6-4747-49cd-b67b-bf8b01975c4c"
  builtin_allowed_locations_rg = "/providers/Microsoft.Authorization/policyDefinitions/e765b5de-1225-4ba3-bd56-1ac6695af988"

  # Policies are defined and assigned at the landing zone management group when the
  # subscription is moved under it; otherwise they are scoped to the subscription.
  use_mg_scope       = var.create_management_groups && var.associate_subscription
  definition_mg_id   = local.use_mg_scope ? azurerm_management_group.root[0].id : null
  assignment_mg_id   = local.use_mg_scope ? azurerm_management_group.child["landingzones"].id : null
  subscription_scope = data.azurerm_subscription.current.id
}

# -----------------------------------------------------------------------------
# Management group hierarchy (Cloud Adoption Framework style)
#
#   <root>
#   ├── platform
#   │   ├── connectivity
#   │   ├── identity
#   │   └── management
#   ├── landingzones
#   │   ├── corp
#   │   └── online
#   ├── sandbox
#   └── decommissioned
# -----------------------------------------------------------------------------
resource "azurerm_management_group" "root" {
  count = var.create_management_groups ? 1 : 0

  name                       = local.mg_prefix
  display_name               = "${var.display_name_prefix} (${var.environment})"
  parent_management_group_id = var.parent_management_group_id
}

resource "azurerm_management_group" "child" {
  for_each = var.create_management_groups ? toset(["platform", "landingzones", "sandbox", "decommissioned"]) : toset([])

  name                       = "${local.mg_prefix}-${each.key}"
  display_name               = title(each.key)
  parent_management_group_id = azurerm_management_group.root[0].id
}

resource "azurerm_management_group" "platform_child" {
  for_each = var.create_management_groups ? toset(["connectivity", "identity", "management"]) : toset([])

  name                       = "${local.mg_prefix}-${each.key}"
  display_name               = title(each.key)
  parent_management_group_id = azurerm_management_group.child["platform"].id
}

resource "azurerm_management_group" "landingzone_child" {
  for_each = var.create_management_groups ? toset(["corp", "online"]) : toset([])

  name                       = "${local.mg_prefix}-${each.key}"
  display_name               = title(each.key)
  parent_management_group_id = azurerm_management_group.child["landingzones"].id
}

# Moving a subscription between management groups is a tenant-level change, so it is opt-in.
resource "azurerm_management_group_subscription_association" "corp" {
  count = local.use_mg_scope ? 1 : 0

  management_group_id = azurerm_management_group.landingzone_child["corp"].id
  subscription_id     = local.subscription_scope
}

# -----------------------------------------------------------------------------
# Custom policy definitions
# -----------------------------------------------------------------------------
resource "azurerm_policy_definition" "deny_public_ip" {
  name                = "${var.name_prefix}-deny-public-ip"
  policy_type         = "Custom"
  mode                = "All"
  display_name        = "Deny public IP addresses outside approved platform resource groups"
  description         = "Blocks (or audits) creation of public IP addresses. Platform resource groups such as the hub are excluded at assignment time."
  management_group_id = local.definition_mg_id

  metadata = jsonencode({ category = "Network", version = "1.0.0" })

  parameters = jsonencode({
    effect = {
      type          = "String"
      allowedValues = ["Audit", "Deny", "Disabled"]
      defaultValue  = "Deny"
      metadata      = { displayName = "Effect" }
    }
  })

  policy_rule = jsonencode({
    "if"   = { field = "type", equals = "Microsoft.Network/publicIPAddresses" }
    "then" = { effect = "[parameters('effect')]" }
  })
}

resource "azurerm_policy_definition" "require_rg_tag" {
  name                = "${var.name_prefix}-require-rg-tag"
  policy_type         = "Custom"
  mode                = "All"
  display_name        = "Require a tag on resource groups"
  description         = "Resource groups must carry the given tag (cost allocation and ownership)."
  management_group_id = local.definition_mg_id

  metadata = jsonencode({ category = "Tags", version = "1.0.0" })

  parameters = jsonencode({
    tagName = {
      type     = "String"
      metadata = { displayName = "Tag name" }
    }
    effect = {
      type          = "String"
      allowedValues = ["Audit", "Deny", "Disabled"]
      defaultValue  = "Deny"
      metadata      = { displayName = "Effect" }
    }
  })

  policy_rule = jsonencode({
    "if" = {
      allOf = [
        { field = "type", equals = "Microsoft.Resources/subscriptions/resourceGroups" },
        { field = "[concat('tags[', parameters('tagName'), ']')]", exists = "false" }
      ]
    }
    "then" = { effect = "[parameters('effect')]" }
  })
}

# -----------------------------------------------------------------------------
# Baseline initiative: allowed regions, no public IPs, required tags
# -----------------------------------------------------------------------------
resource "azurerm_policy_set_definition" "baseline" {
  name                = "${var.name_prefix}-baseline"
  policy_type         = "Custom"
  display_name        = "Banking landing zone baseline (${var.environment})"
  description         = "Allowed regions, deny public IPs and required resource group tags."
  management_group_id = local.definition_mg_id

  metadata = jsonencode({ category = "Landing Zone", version = "1.0.0" })

  parameters = jsonencode({
    allowedLocations = {
      type     = "Array"
      metadata = { displayName = "Allowed locations", strongType = "location" }
    }
    publicIpEffect = {
      type          = "String"
      allowedValues = ["Audit", "Deny", "Disabled"]
      defaultValue  = "Deny"
    }
    requiredTagEffect = {
      type          = "String"
      allowedValues = ["Audit", "Deny", "Disabled"]
      defaultValue  = "Deny"
    }
  })

  policy_definition_reference {
    reference_id         = "allowedLocations"
    policy_definition_id = local.builtin_allowed_locations
    parameter_values = jsonencode({
      listOfAllowedLocations = { value = "[parameters('allowedLocations')]" }
    })
  }

  policy_definition_reference {
    reference_id         = "allowedLocationsResourceGroups"
    policy_definition_id = local.builtin_allowed_locations_rg
    parameter_values = jsonencode({
      listOfAllowedLocations = { value = "[parameters('allowedLocations')]" }
    })
  }

  policy_definition_reference {
    reference_id         = "denyPublicIp"
    policy_definition_id = azurerm_policy_definition.deny_public_ip.id
    parameter_values = jsonencode({
      effect = { value = "[parameters('publicIpEffect')]" }
    })
  }

  dynamic "policy_definition_reference" {
    for_each = toset(var.required_tags)
    content {
      reference_id         = "requireTag-${policy_definition_reference.value}"
      policy_definition_id = azurerm_policy_definition.require_rg_tag.id
      parameter_values = jsonencode({
        tagName = { value = policy_definition_reference.value }
        effect  = { value = "[parameters('requiredTagEffect')]" }
      })
    }
  }
}

locals {
  assignment_parameters = jsonencode({
    allowedLocations  = { value = var.allowed_locations }
    publicIpEffect    = { value = var.public_ip_policy_effect }
    requiredTagEffect = { value = var.required_tag_policy_effect }
  })
}

resource "azurerm_management_group_policy_assignment" "baseline" {
  count = local.use_mg_scope ? 1 : 0

  name                 = substr("${var.name_prefix}-baseline", 0, 24)
  display_name         = "Banking landing zone baseline (${var.environment})"
  management_group_id  = local.assignment_mg_id
  policy_definition_id = azurerm_policy_set_definition.baseline.id
  parameters           = local.assignment_parameters
  not_scopes           = var.policy_excluded_scopes

  non_compliance_message {
    content = "Blocked by the landing zone baseline: use an allowed region, avoid public IPs outside the hub and tag resource groups."
  }
}

resource "azurerm_subscription_policy_assignment" "baseline" {
  count = local.use_mg_scope ? 0 : 1

  name                 = "${var.name_prefix}-baseline"
  display_name         = "Banking landing zone baseline (${var.environment})"
  subscription_id      = local.subscription_scope
  policy_definition_id = azurerm_policy_set_definition.baseline.id
  parameters           = local.assignment_parameters
  not_scopes           = var.policy_excluded_scopes

  non_compliance_message {
    content = "Blocked by the landing zone baseline: use an allowed region, avoid public IPs outside the hub and tag resource groups."
  }
}

# -----------------------------------------------------------------------------
# Cost guardrail
# -----------------------------------------------------------------------------
resource "azurerm_consumption_budget_subscription" "this" {
  name            = "budget-${var.name_prefix}"
  subscription_id = local.subscription_scope
  amount          = var.monthly_budget_amount
  time_grain      = "Monthly"

  time_period {
    start_date = var.budget_start_date
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    threshold_type = "Actual"
    contact_emails = var.budget_contact_emails
    contact_groups = var.budget_action_group_ids
    contact_roles  = ["Owner"]
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    threshold_type = "Forecasted"
    contact_emails = var.budget_contact_emails
    contact_groups = var.budget_action_group_ids
    contact_roles  = ["Owner"]
  }

  lifecycle {
    # Azure rejects moving the start date backwards; keep the original month.
    ignore_changes = [time_period]
  }
}

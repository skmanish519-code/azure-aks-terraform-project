locals {
  servicebus_private = var.servicebus_sku == "Premium"
}

# -----------------------------------------------------------------------------
# API Management (Developer tier, no SLA) - optional, takes ~45 minutes to create
# -----------------------------------------------------------------------------
resource "azurerm_api_management" "this" {
  count = var.enable_apim ? 1 : 0

  name                = "apim-${var.name_prefix}-${var.unique_suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  publisher_name      = var.apim_publisher_name
  publisher_email     = var.apim_publisher_email
  sku_name            = "Developer_1"
  min_api_version     = "2021-08-01"
  tags                = var.tags

  identity {
    type = "SystemAssigned"
  }

  protocols {
    http2_enabled = true
  }

  security {
    tls_rsa_with_aes128_cbc_sha_ciphers_enabled = false
    tls_rsa_with_aes256_cbc_sha_ciphers_enabled = false
    triple_des_ciphers_enabled                  = false
  }
}

resource "azurerm_api_management_api" "accounts" {
  count = var.enable_apim ? 1 : 0

  name                  = "accounts-api"
  resource_group_name   = var.resource_group_name
  api_management_name   = azurerm_api_management.this[0].name
  revision              = "1"
  display_name          = "Accounts API"
  path                  = "accounts"
  protocols             = ["https"]
  service_url           = var.apim_backend_url
  subscription_required = true
}

# -----------------------------------------------------------------------------
# Service Bus: payments queue and transactions topic (Entra auth only)
# -----------------------------------------------------------------------------
resource "azurerm_servicebus_namespace" "this" {
  name                          = "sbns-${var.name_prefix}-${var.unique_suffix}"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  sku                           = var.servicebus_sku
  capacity                      = local.servicebus_private ? 1 : 0
  premium_messaging_partitions  = local.servicebus_private ? 1 : 0
  local_auth_enabled            = false
  public_network_access_enabled = !local.servicebus_private
  minimum_tls_version           = "1.2"
  tags                          = var.tags

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_servicebus_queue" "payments" {
  name                                 = "payments"
  namespace_id                         = azurerm_servicebus_namespace.this.id
  max_delivery_count                   = 10
  dead_lettering_on_message_expiration = true
  requires_duplicate_detection         = true
  lock_duration                        = "PT1M"
}

resource "azurerm_servicebus_topic" "transactions" {
  name                         = "transactions"
  namespace_id                 = azurerm_servicebus_namespace.this.id
  requires_duplicate_detection = true
}

resource "azurerm_servicebus_subscription" "fraud_check" {
  name                                 = "fraud-check"
  topic_id                             = azurerm_servicebus_topic.transactions.id
  max_delivery_count                   = 10
  dead_lettering_on_message_expiration = true
}

resource "azurerm_private_endpoint" "servicebus" {
  count = local.servicebus_private ? 1 : 0

  name                = "pe-${azurerm_servicebus_namespace.this.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "psc-${azurerm_servicebus_namespace.this.name}"
    private_connection_resource_id = azurerm_servicebus_namespace.this.id
    subresource_names              = ["namespace"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.servicebus_private_dns_zone_id]
  }
}

# -----------------------------------------------------------------------------
# Event Grid: custom topic for account events, delivered to the payments queue
# -----------------------------------------------------------------------------
resource "azurerm_eventgrid_topic" "this" {
  name                          = "evgt-${var.name_prefix}-${var.unique_suffix}"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  input_schema                  = "CloudEventSchemaV1_0"
  local_auth_enabled            = false
  public_network_access_enabled = true
  tags                          = var.tags

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_role_assignment" "eventgrid_to_servicebus" {
  scope                = azurerm_servicebus_queue.payments.id
  role_definition_name = "Azure Service Bus Data Sender"
  principal_id         = azurerm_eventgrid_topic.this.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_eventgrid_event_subscription" "to_payments_queue" {
  name                          = "evgs-payments-queue"
  scope                         = azurerm_eventgrid_topic.this.id
  event_delivery_schema         = "CloudEventSchemaV1_0"
  service_bus_queue_endpoint_id = azurerm_servicebus_queue.payments.id

  delivery_identity {
    type = "SystemAssigned"
  }

  retry_policy {
    max_delivery_attempts = 30
    event_time_to_live    = 1440
  }

  depends_on = [azurerm_role_assignment.eventgrid_to_servicebus]
}

# -----------------------------------------------------------------------------
# Logic App (Consumption): HTTP-triggered payment intake workflow
# -----------------------------------------------------------------------------
resource "azurerm_logic_app_workflow" "payments_intake" {
  name                = "logic-${var.name_prefix}-payments-intake"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_logic_app_trigger_http_request" "payments_intake" {
  name         = "payment-request"
  logic_app_id = azurerm_logic_app_workflow.payments_intake.id
  method       = "POST"

  schema = jsonencode({
    type = "object"
    properties = {
      paymentId = { type = "string" }
      amount    = { type = "number" }
      currency  = { type = "string" }
    }
    required = ["paymentId", "amount", "currency"]
  })
}

resource "azurerm_logic_app_action_custom" "accepted" {
  name         = "accepted"
  logic_app_id = azurerm_logic_app_workflow.payments_intake.id

  body = jsonencode({
    type     = "Response"
    kind     = "Http"
    runAfter = {}
    inputs = {
      statusCode = 202
      body = {
        status    = "accepted"
        paymentId = "@{triggerBody()?['paymentId']}"
      }
    }
  })
}

resource "azurerm_role_assignment" "logic_app_to_servicebus" {
  scope                = azurerm_servicebus_namespace.this.id
  role_definition_name = "Azure Service Bus Data Sender"
  principal_id         = azurerm_logic_app_workflow.payments_intake.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}

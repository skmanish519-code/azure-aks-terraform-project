locals {
  gw_name = "agw-${var.name_prefix}-${var.location_short}"

  frontend_ip_name  = "fe-public"
  frontend_port     = "fe-port-http"
  backend_pool      = "be-webapp"
  backend_settings  = "be-settings-https"
  probe_name        = "probe-webapp-health"
  http_listener     = "listener-http"
  routing_rule_name = "rule-webapp"
}

resource "azurerm_web_application_firewall_policy" "this" {
  name                = "wafp-${var.name_prefix}-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  policy_settings {
    enabled                     = true
    mode                        = var.waf_mode
    request_body_check          = true
    max_request_body_size_in_kb = 128
    file_upload_limit_in_mb     = 100
  }

  managed_rules {
    managed_rule_set {
      type    = "OWASP"
      version = "3.2"
    }

    managed_rule_set {
      type    = "Microsoft_BotManagerRuleSet"
      version = "1.0"
    }
  }
}

resource "azurerm_public_ip" "this" {
  name                = "pip-${local.gw_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = var.availability_zones
  tags                = var.tags
}

resource "azurerm_application_gateway" "this" {
  name                = local.gw_name
  location            = var.location
  resource_group_name = var.resource_group_name
  firewall_policy_id  = azurerm_web_application_firewall_policy.this.id
  zones               = var.availability_zones
  http2_enabled       = true
  tags                = var.tags

  sku {
    name = "WAF_v2"
    tier = "WAF_v2"
  }

  autoscale_configuration {
    min_capacity = var.min_capacity
    max_capacity = var.max_capacity
  }

  ssl_policy {
    policy_type = "Predefined"
    policy_name = "AppGwSslPolicy20220101"
  }

  gateway_ip_configuration {
    name      = "gw-ipconfig"
    subnet_id = var.subnet_id
  }

  frontend_ip_configuration {
    name                 = local.frontend_ip_name
    public_ip_address_id = azurerm_public_ip.this.id
  }

  # Demo listener on HTTP. Add an HTTPS listener with a Key Vault certificate for real traffic.
  frontend_port {
    name = local.frontend_port
    port = 80
  }

  backend_address_pool {
    name  = local.backend_pool
    fqdns = var.backend_fqdns
  }

  probe {
    name                                      = local.probe_name
    protocol                                  = "Https"
    path                                      = "/health"
    interval                                  = 30
    timeout                                   = 30
    unhealthy_threshold                       = 3
    pick_host_name_from_backend_http_settings = true

    match {
      status_code = ["200-399"]
    }
  }

  backend_http_settings {
    name                                = local.backend_settings
    cookie_based_affinity               = "Disabled"
    port                                = 443
    protocol                            = "Https"
    request_timeout                     = 30
    pick_host_name_from_backend_address = true
    probe_name                          = local.probe_name
  }

  http_listener {
    name                           = local.http_listener
    frontend_ip_configuration_name = local.frontend_ip_name
    frontend_port_name             = local.frontend_port
    protocol                       = "Http"
  }

  request_routing_rule {
    name                       = local.routing_rule_name
    priority                   = 100
    rule_type                  = "Basic"
    http_listener_name         = local.http_listener
    backend_address_pool_name  = local.backend_pool
    backend_http_settings_name = local.backend_settings
  }
}

locals {
  subnet_prefixes = {
    firewall    = cidrsubnet(var.address_space, 10, 0) # /26 AzureFirewallSubnet
    bastion     = cidrsubnet(var.address_space, 10, 1) # /26 AzureBastionSubnet
    gateway     = cidrsubnet(var.address_space, 11, 4) # /27 GatewaySubnet
    app_gateway = cidrsubnet(var.address_space, 8, 1)  # /24 application gateway
    shared      = cidrsubnet(var.address_space, 8, 2)  # /24 shared services
  }
}

resource "azurerm_virtual_network" "hub" {
  name                = "vnet-${var.name_prefix}-hub-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.address_space]
  tags                = var.tags
}

# -----------------------------------------------------------------------------
# Subnets. The special names are required by Azure for each service.
# -----------------------------------------------------------------------------
resource "azurerm_subnet" "firewall" {
  name                 = "AzureFirewallSubnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [local.subnet_prefixes.firewall]
}

resource "azurerm_subnet" "bastion" {
  name                 = "AzureBastionSubnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [local.subnet_prefixes.bastion]
}

resource "azurerm_subnet" "gateway" {
  name                 = "GatewaySubnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [local.subnet_prefixes.gateway]
}

resource "azurerm_subnet" "app_gateway" {
  name                 = "snet-appgw"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [local.subnet_prefixes.app_gateway]
}

resource "azurerm_subnet" "shared" {
  name                              = "snet-shared"
  resource_group_name               = var.resource_group_name
  virtual_network_name              = azurerm_virtual_network.hub.name
  address_prefixes                  = [local.subnet_prefixes.shared]
  private_endpoint_network_policies = "Enabled"
}

# Azure Bastion accepts an NSG only with exactly these flows open.
locals {
  bastion_rules = [
    { name = "AllowHttpsInbound", priority = 120, direction = "Inbound", src = "Internet", dst = "*", ports = ["443"] },
    { name = "AllowGatewayManagerInbound", priority = 130, direction = "Inbound", src = "GatewayManager", dst = "*", ports = ["443"] },
    { name = "AllowAzureLoadBalancerInbound", priority = 140, direction = "Inbound", src = "AzureLoadBalancer", dst = "*", ports = ["443"] },
    { name = "AllowBastionHostCommunication", priority = 150, direction = "Inbound", src = "VirtualNetwork", dst = "VirtualNetwork", ports = ["8080", "5701"] },
    { name = "AllowSshRdpOutbound", priority = 100, direction = "Outbound", src = "*", dst = "VirtualNetwork", ports = ["22", "3389"] },
    { name = "AllowAzureCloudOutbound", priority = 110, direction = "Outbound", src = "*", dst = "AzureCloud", ports = ["443"] },
    { name = "AllowBastionCommunicationOutbound", priority = 120, direction = "Outbound", src = "VirtualNetwork", dst = "VirtualNetwork", ports = ["8080", "5701"] },
    { name = "AllowHttpOutbound", priority = 130, direction = "Outbound", src = "*", dst = "Internet", ports = ["80"] },
  ]
}

resource "azurerm_network_security_group" "bastion" {
  name                = "nsg-${var.name_prefix}-bastion-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  dynamic "security_rule" {
    for_each = local.bastion_rules
    content {
      name                       = security_rule.value.name
      priority                   = security_rule.value.priority
      direction                  = security_rule.value.direction
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_ranges    = security_rule.value.ports
      source_address_prefix      = security_rule.value.src
      destination_address_prefix = security_rule.value.dst
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "bastion" {
  subnet_id                 = azurerm_subnet.bastion.id
  network_security_group_id = azurerm_network_security_group.bastion.id
}

# Application Gateway v2 needs the GatewayManager ports open on its subnet.
resource "azurerm_network_security_group" "app_gateway" {
  name                = "nsg-${var.name_prefix}-appgw-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  security_rule {
    name                       = "AllowGatewayManager"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "65200-65535"
    source_address_prefix      = "GatewayManager"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowAzureLoadBalancer"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "AzureLoadBalancer"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowHttpsHttpInbound"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["80", "443"]
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "app_gateway" {
  subnet_id                 = azurerm_subnet.app_gateway.id
  network_security_group_id = azurerm_network_security_group.app_gateway.id
}

resource "azurerm_network_security_group" "shared" {
  name                = "nsg-${var.name_prefix}-shared-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  security_rule {
    name                       = "DenyInternetInbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "shared" {
  subnet_id                 = azurerm_subnet.shared.id
  network_security_group_id = azurerm_network_security_group.shared.id
}

# -----------------------------------------------------------------------------
# Azure Firewall (Standard) with a firewall policy
# -----------------------------------------------------------------------------
resource "azurerm_public_ip" "firewall" {
  count = var.enable_firewall ? 1 : 0

  name                = "pip-${var.name_prefix}-afw-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = var.availability_zones
  tags                = var.tags
}

resource "azurerm_firewall_policy" "this" {
  count = var.enable_firewall ? 1 : 0

  name                     = "afwp-${var.name_prefix}-${var.location_short}"
  location                 = var.location
  resource_group_name      = var.resource_group_name
  sku                      = "Standard"
  threat_intelligence_mode = "Deny"
  tags                     = var.tags

  dns {
    proxy_enabled = true
  }
}

resource "azurerm_firewall_policy_rule_collection_group" "platform" {
  count = var.enable_firewall ? 1 : 0

  name               = "rcg-platform"
  firewall_policy_id = azurerm_firewall_policy.this[0].id
  priority           = 200

  network_rule_collection {
    name     = "allow-platform-network"
    priority = 200
    action   = "Allow"

    rule {
      name                  = "dns-ntp"
      protocols             = ["UDP"]
      source_addresses      = var.spoke_address_spaces
      destination_addresses = ["*"]
      destination_ports     = ["53", "123"]
    }

    rule {
      name                  = "azure-monitor"
      protocols             = ["TCP"]
      source_addresses      = var.spoke_address_spaces
      destination_addresses = ["AzureMonitor"]
      destination_ports     = ["443"]
    }

    rule {
      name                  = "spoke-to-spoke"
      protocols             = ["TCP"]
      source_addresses      = var.spoke_address_spaces
      destination_addresses = var.spoke_address_spaces
      destination_ports     = ["443", "1433", "5671", "5672"]
    }
  }

  application_rule_collection {
    name     = "allow-platform-fqdns"
    priority = 300
    action   = "Allow"

    rule {
      name                  = "aks-required"
      source_addresses      = var.spoke_address_spaces
      destination_fqdn_tags = ["AzureKubernetesService"]

      protocols {
        type = "Https"
        port = 443
      }
      protocols {
        type = "Http"
        port = 80
      }
    }

    rule {
      name             = "azure-and-os-updates"
      source_addresses = var.spoke_address_spaces
      destination_fqdns = [
        "mcr.microsoft.com",
        "*.data.mcr.microsoft.com",
        "management.azure.com",
        "login.microsoftonline.com",
        "packages.microsoft.com",
        "*.ubuntu.com",
        "*.azurecr.io",
        "*.blob.core.windows.net",
      ]

      protocols {
        type = "Https"
        port = 443
      }
      protocols {
        type = "Http"
        port = 80
      }
    }
  }
}

resource "azurerm_firewall" "this" {
  count = var.enable_firewall ? 1 : 0

  name                = "afw-${var.name_prefix}-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku_name            = "AZFW_VNet"
  sku_tier            = "Standard"
  firewall_policy_id  = azurerm_firewall_policy.this[0].id
  zones               = var.availability_zones
  tags                = var.tags

  ip_configuration {
    name                 = "ipconfig"
    subnet_id            = azurerm_subnet.firewall.id
    public_ip_address_id = azurerm_public_ip.firewall[0].id
  }

  # Rules must be in place before spokes start sending traffic through the firewall.
  depends_on = [azurerm_firewall_policy_rule_collection_group.platform]
}

# -----------------------------------------------------------------------------
# Azure Bastion
# -----------------------------------------------------------------------------
resource "azurerm_public_ip" "bastion" {
  count = var.enable_bastion ? 1 : 0

  name                = "pip-${var.name_prefix}-bas-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = var.availability_zones
  tags                = var.tags
}

resource "azurerm_bastion_host" "this" {
  count = var.enable_bastion ? 1 : 0

  name                = "bas-${var.name_prefix}-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = var.bastion_sku
  tunneling_enabled   = var.bastion_sku == "Basic" ? false : true
  tags                = var.tags

  ip_configuration {
    name                 = "ipconfig"
    subnet_id            = azurerm_subnet.bastion.id
    public_ip_address_id = azurerm_public_ip.bastion[0].id
  }

  depends_on = [azurerm_subnet_network_security_group_association.bastion]
}

# -----------------------------------------------------------------------------
# Optional site-to-site VPN gateway (zone-redundant SKU)
# -----------------------------------------------------------------------------
resource "azurerm_public_ip" "vpn" {
  count = var.enable_vpn_gateway ? 1 : 0

  name                = "pip-${var.name_prefix}-vgw-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"]
  tags                = var.tags
}

resource "azurerm_virtual_network_gateway" "vpn" {
  count = var.enable_vpn_gateway ? 1 : 0

  name                = "vgw-${var.name_prefix}-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  type                = "Vpn"
  vpn_type            = "RouteBased"
  sku                 = var.vpn_gateway_sku
  generation          = "Generation1"
  active_active       = false
  bgp_enabled         = false
  tags                = var.tags

  ip_configuration {
    name                          = "vnetGatewayConfig"
    public_ip_address_id          = azurerm_public_ip.vpn[0].id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.gateway.id
  }
}

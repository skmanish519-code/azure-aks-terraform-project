locals {
  subnets = merge([
    for spoke_key, spoke in var.spokes : {
      for subnet_key, subnet in spoke.subnets : "${spoke_key}-${subnet_key}" => merge(subnet, {
        spoke_key  = spoke_key
        subnet_key = subnet_key
      })
    }
  ]...)

  nsg_subnets   = { for k, s in local.subnets : k => s if s.create_nsg }
  route_subnets = { for k, s in local.subnets : k => s if s.route_via_firewall && var.route_via_firewall }

  # Every zone is linked to the hub and to every spoke so any VNet resolves private endpoints.
  dns_links = merge(
    { for zone in var.private_dns_zones : "${zone}|hub" => { zone = zone, vnet_id = var.hub_vnet_id, vnet_key = "hub" } },
    merge([
      for spoke_key in keys(var.spokes) : {
        for zone in var.private_dns_zones : "${zone}|${spoke_key}" => { zone = zone, vnet_id = azurerm_virtual_network.spoke[spoke_key].id, vnet_key = spoke_key }
      }
    ]...)
  )
}

resource "azurerm_virtual_network" "spoke" {
  for_each = var.spokes

  name                = "vnet-${var.name_prefix}-${each.key}-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [each.value.address_space]
  tags                = var.tags
}

resource "azurerm_subnet" "this" {
  for_each = local.subnets

  name                              = "snet-${each.value.subnet_key}"
  resource_group_name               = var.resource_group_name
  virtual_network_name              = azurerm_virtual_network.spoke[each.value.spoke_key].name
  address_prefixes                  = [each.value.address_prefix]
  service_endpoints                 = each.value.service_endpoints
  private_endpoint_network_policies = each.value.private_endpoint_network_policies

  dynamic "delegation" {
    for_each = each.value.delegation == null ? [] : [each.value.delegation]
    content {
      name = delegation.value.name
      service_delegation {
        name    = delegation.value.service_name
        actions = delegation.value.actions
      }
    }
  }
}

# -----------------------------------------------------------------------------
# Network security groups (one per subnet)
# -----------------------------------------------------------------------------
resource "azurerm_network_security_group" "this" {
  for_each = local.nsg_subnets

  name                = "nsg-${var.name_prefix}-${each.key}-${var.location_short}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  dynamic "security_rule" {
    for_each = each.value.nsg_rules
    content {
      name                       = security_rule.value.name
      priority                   = security_rule.value.priority
      direction                  = security_rule.value.direction
      access                     = security_rule.value.access
      protocol                   = security_rule.value.protocol
      source_port_range          = "*"
      destination_port_range     = security_rule.value.destination_port_range
      source_address_prefix      = security_rule.value.source_address_prefix
      destination_address_prefix = security_rule.value.destination_address_prefix
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "this" {
  for_each = local.nsg_subnets

  subnet_id                 = azurerm_subnet.this[each.key].id
  network_security_group_id = azurerm_network_security_group.this[each.key].id
}

# -----------------------------------------------------------------------------
# Default route through the hub firewall
# -----------------------------------------------------------------------------
resource "azurerm_route_table" "spoke" {
  for_each = var.route_via_firewall ? var.spokes : {}

  name                          = "rt-${var.name_prefix}-${each.key}-${var.location_short}"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  bgp_route_propagation_enabled = false
  tags                          = var.tags

  route {
    name                   = "default-via-firewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.firewall_private_ip
  }
}

resource "azurerm_subnet_route_table_association" "this" {
  for_each = local.route_subnets

  subnet_id      = azurerm_subnet.this[each.key].id
  route_table_id = azurerm_route_table.spoke[each.value.spoke_key].id
}

# -----------------------------------------------------------------------------
# Hub <-> spoke peering
# -----------------------------------------------------------------------------
resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  for_each = var.spokes

  name                         = "peer-hub-to-${each.key}"
  resource_group_name          = var.hub_resource_group_name
  virtual_network_name         = var.hub_vnet_name
  remote_virtual_network_id    = azurerm_virtual_network.spoke[each.key].id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
  allow_gateway_transit        = var.hub_gateway_id != null
}

resource "azurerm_virtual_network_peering" "spoke_to_hub" {
  for_each = var.spokes

  name                         = "peer-${each.key}-to-hub"
  resource_group_name          = var.resource_group_name
  virtual_network_name         = azurerm_virtual_network.spoke[each.key].name
  remote_virtual_network_id    = var.hub_vnet_id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
  # Referencing the gateway ID also makes this wait for the gateway to exist.
  use_remote_gateways = var.hub_gateway_id != null

  depends_on = [azurerm_virtual_network_peering.hub_to_spoke]
}

# -----------------------------------------------------------------------------
# Private DNS zones for private endpoints
# -----------------------------------------------------------------------------
resource "azurerm_private_dns_zone" "this" {
  for_each = toset(var.private_dns_zones)

  name                = each.value
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each = local.dns_links

  name                  = "link-${each.value.vnet_key}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.this[each.value.zone].name
  virtual_network_id    = each.value.vnet_id
  registration_enabled  = false
  tags                  = var.tags
}

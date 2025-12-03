resource "azurerm_public_ip" "this" {
  count = var.type == "public" ? 1 : 0

  name                = "${var.name}-pip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_lb" "this" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"
  tags                = var.tags

  dynamic "frontend_ip_configuration" {
    for_each = var.type == "public" ? [1] : []
    content {
      name                 = "${var.name}-frontend"
      public_ip_address_id = azurerm_public_ip.this[0].id
    }
  }

  dynamic "frontend_ip_configuration" {
    for_each = var.type == "private" ? [1] : []
    content {
      name                          = "${var.name}-frontend"
      subnet_id                     = var.subnet_id
      private_ip_address_allocation = "Dynamic"
    }
  }
}

resource "azurerm_lb_backend_address_pool" "this" {
  loadbalancer_id = azurerm_lb.this.id
  name            = "${var.name}-backend-pool"
}

resource "azurerm_lb_probe" "this" {
  for_each = var.health_probes

  loadbalancer_id = azurerm_lb.this.id
  name            = each.value.name
  protocol        = each.value.protocol
  port            = each.value.port
  request_path    = lookup(each.value, "request_path", null)
}

resource "azurerm_lb_rule" "this" {
  for_each = var.lb_rules

  loadbalancer_id                = azurerm_lb.this.id
  name                           = each.value.name
  protocol                       = each.value.protocol
  frontend_port                  = each.value.frontend_port
  backend_port                   = each.value.backend_port
  frontend_ip_configuration_name = "${var.name}-frontend"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.this.id]
  probe_id                       = azurerm_lb_probe.this[each.value.probe_key].id
}

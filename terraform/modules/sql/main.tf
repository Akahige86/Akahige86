resource "azurerm_mssql_server" "this" {
  name                         = var.server_name
  resource_group_name          = var.resource_group_name
  location                     = var.location
  version                      = var.server_version
  administrator_login          = var.administrator_login
  administrator_login_password = var.administrator_login_password
  minimum_tls_version          = var.minimum_tls_version
  tags                         = var.tags

  dynamic "azuread_administrator" {
    for_each = var.azuread_administrator != null ? [var.azuread_administrator] : []
    content {
      login_username = azuread_administrator.value.login_username
      object_id      = azuread_administrator.value.object_id
    }
  }
}

resource "azurerm_mssql_database" "this" {
  for_each = var.databases

  name                        = each.value.name
  server_id                   = azurerm_mssql_server.this.id
  collation                   = lookup(each.value, "collation", "SQL_Latin1_General_CP1_CI_AS")
  license_type                = lookup(each.value, "license_type", null)
  max_size_gb                 = lookup(each.value, "max_size_gb", null)
  read_scale                  = lookup(each.value, "read_scale", false)
  sku_name                    = lookup(each.value, "sku_name", "Basic")
  zone_redundant              = lookup(each.value, "zone_redundant", false)
  tags                        = merge(var.tags, lookup(each.value, "tags", {}))
}

resource "azurerm_mssql_firewall_rule" "this" {
  for_each = var.firewall_rules

  name             = each.value.name
  server_id        = azurerm_mssql_server.this.id
  start_ip_address = each.value.start_ip_address
  end_ip_address   = each.value.end_ip_address
}

resource "azurerm_mssql_virtual_network_rule" "this" {
  for_each = var.virtual_network_rules

  name      = each.value.name
  server_id = azurerm_mssql_server.this.id
  subnet_id = each.value.subnet_id
}

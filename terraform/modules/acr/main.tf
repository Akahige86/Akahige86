resource "azurerm_container_registry" "main" {
  name                = "acr${var.project_name}${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.sku
  admin_enabled       = false

  # Geo-replication for production
  dynamic "georeplications" {
    for_each = var.environment == "prod" ? var.georeplications : []
    content {
      location = georeplications.value.location
      tags     = var.tags
    }
  }

  # Network rules
  network_rule_set {
    default_action = var.environment == "prod" ? "Deny" : "Allow"

    dynamic "ip_rule" {
      for_each = var.allowed_ips
      content {
        action   = "Allow"
        ip_range = ip_rule.value
      }
    }
  }

  # Image retention policy
  retention_policy {
    days    = var.retention_days
    enabled = true
  }

  # Trust policy
  trust_policy {
    enabled = var.environment == "prod" ? true : false
  }

  tags = var.tags
}

# Private endpoint for ACR (optional, for production)
resource "azurerm_private_endpoint" "acr" {
  count = var.enable_private_endpoint ? 1 : 0

  name                = "pe-acr-${var.project_name}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "psc-acr"
    private_connection_resource_id = azurerm_container_registry.main.id
    is_manual_connection           = false
    subresource_names              = ["registry"]
  }

  tags = var.tags
}

# Outputs
output "acr_id" {
  value = azurerm_container_registry.main.id
}

output "acr_login_server" {
  value = azurerm_container_registry.main.login_server
}

output "acr_name" {
  value = azurerm_container_registry.main.name
}

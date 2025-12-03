resource "azurerm_container_group" "this" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  os_type             = var.os_type
  dns_name_label      = var.dns_name_label
  ip_address_type     = var.ip_address_type
  subnet_ids          = var.subnet_ids
  tags                = var.tags

  dynamic "container" {
    for_each = var.containers
    content {
      name   = container.value.name
      image  = container.value.image
      cpu    = container.value.cpu
      memory = container.value.memory

      dynamic "ports" {
        for_each = lookup(container.value, "ports", [])
        content {
          port     = ports.value.port
          protocol = lookup(ports.value, "protocol", "TCP")
        }
      }

      dynamic "environment_variables" {
        for_each = lookup(container.value, "environment_variables", {})
        content {
          name  = environment_variables.key
          value = environment_variables.value
        }
      }

      dynamic "secure_environment_variables" {
        for_each = lookup(container.value, "secure_environment_variables", {})
        content {
          name  = secure_environment_variables.key
          value = secure_environment_variables.value
        }
      }
    }
  }

  dynamic "image_registry_credential" {
    for_each = var.image_registry_credential != null ? [var.image_registry_credential] : []
    content {
      server   = image_registry_credential.value.server
      username = image_registry_credential.value.username
      password = image_registry_credential.value.password
    }
  }
}

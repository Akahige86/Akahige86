resource "azurerm_machine_learning_workspace" "main" {
  name                    = "mlw-${var.project_name}-${var.environment}"
  location                = var.location
  resource_group_name     = var.resource_group_name
  application_insights_id = var.application_insights_id
  key_vault_id            = var.key_vault_id
  storage_account_id      = var.storage_account_id
  container_registry_id   = var.container_registry_id

  identity {
    type = "SystemAssigned"
  }

  # High business impact for production
  high_business_impact = var.environment == "prod" ? true : false

  # Public network access
  public_network_access_enabled = var.environment == "prod" ? false : true

  tags = var.tags
}

# Compute cluster for training
resource "azurerm_machine_learning_compute_cluster" "training" {
  name                          = "training-cluster"
  location                      = var.location
  machine_learning_workspace_id = azurerm_machine_learning_workspace.main.id
  vm_priority                   = "LowPriority" # Use Low Priority for cost savings
  vm_size                       = "Standard_DS3_v2"

  scale_settings {
    min_node_count                       = 0
    max_node_count                       = 4
    scale_down_nodes_after_idle_duration = "PT30S" # 30 seconds
  }

  identity {
    type = "SystemAssigned"
  }

  ssh {
    admin_username = "azureuser"
  }
}

# Compute instance for experimentation
resource "azurerm_machine_learning_compute_instance" "dev" {
  count = var.environment == "dev" ? 1 : 0

  name                          = "dev-instance"
  location                      = var.location
  machine_learning_workspace_id = azurerm_machine_learning_workspace.main.id
  virtual_machine_size          = "Standard_DS2_v2"

  authorization_type = "personal"

  ssh {
    public_key = var.ssh_public_key
  }
}

# Outputs
output "workspace_id" {
  value = azurerm_machine_learning_workspace.main.id
}

output "workspace_name" {
  value = azurerm_machine_learning_workspace.main.name
}

output "workspace_endpoint" {
  value = azurerm_machine_learning_workspace.main.discovery_url
}

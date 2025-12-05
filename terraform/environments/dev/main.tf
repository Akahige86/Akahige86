terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.45"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.11"
    }
  }

  # Backend configuration for remote state
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "stterraformstate001"
    container_name       = "tfstate"
    key                  = "agri-mlops-dev.tfstate"
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy = true
    }
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

provider "azuread" {}

# Get AKS credentials for Kubernetes provider
data "azurerm_kubernetes_cluster" "main" {
  depends_on = [module.aks]

  name                = module.aks.cluster_name
  resource_group_name = azurerm_resource_group.main.name
}

provider "kubernetes" {
  host                   = data.azurerm_kubernetes_cluster.main.kube_config.0.host
  client_certificate     = base64decode(data.azurerm_kubernetes_cluster.main.kube_config.0.client_certificate)
  client_key             = base64decode(data.azurerm_kubernetes_cluster.main.kube_config.0.client_key)
  cluster_ca_certificate = base64decode(data.azurerm_kubernetes_cluster.main.kube_config.0.cluster_ca_certificate)
}

provider "helm" {
  kubernetes {
    host                   = data.azurerm_kubernetes_cluster.main.kube_config.0.host
    client_certificate     = base64decode(data.azurerm_kubernetes_cluster.main.kube_config.0.client_certificate)
    client_key             = base64decode(data.azurerm_kubernetes_cluster.main.kube_config.0.client_key)
    cluster_ca_certificate = base64decode(data.azurerm_kubernetes_cluster.main.kube_config.0.cluster_ca_certificate)
  }
}

# Local variables
locals {
  environment         = "dev"
  location            = var.location
  project_name        = "agri-mlops"
  resource_group_name = "rg-${local.project_name}-${local.environment}"

  common_tags = {
    Environment = local.environment
    Project     = local.project_name
    ManagedBy   = "Terraform"
    CostCenter  = "Engineering"
    Owner       = var.owner_email
  }
}

# Resource Group
resource "azurerm_resource_group" "main" {
  name     = local.resource_group_name
  location = local.location
  tags     = local.common_tags
}

# Networking Module
module "networking" {
  source = "../../modules/networking"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  environment         = local.environment
  project_name        = local.project_name
  tags                = local.common_tags
}

# Azure Container Registry
module "acr" {
  source = "../../modules/acr"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  environment         = local.environment
  project_name        = local.project_name
  tags                = local.common_tags
}

# Azure Kubernetes Service
module "aks" {
  source = "../../modules/aks"

  resource_group_name     = azurerm_resource_group.main.name
  location                = azurerm_resource_group.main.location
  environment             = local.environment
  project_name            = local.project_name
  vnet_subnet_id          = module.networking.aks_subnet_id
  node_count              = var.aks_node_count
  node_size               = var.aks_node_size
  enable_auto_scaling     = true
  min_node_count          = var.aks_min_nodes
  max_node_count          = var.aks_max_nodes
  tags                    = local.common_tags
}

# Grant AKS access to ACR
resource "azurerm_role_assignment" "aks_acr_pull" {
  principal_id                     = module.aks.kubelet_identity_object_id
  role_definition_name             = "AcrPull"
  scope                            = module.acr.acr_id
  skip_service_principal_aad_check = true
}

# Azure Key Vault
module "keyvault" {
  source = "../../modules/keyvault"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  environment         = local.environment
  project_name        = local.project_name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  tags                = local.common_tags
}

# Storage Account and Data Lake
module "storage" {
  source = "../../modules/storage"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  environment         = local.environment
  project_name        = local.project_name
  tags                = local.common_tags
}

# Azure Machine Learning Workspace
module "ml_workspace" {
  source = "../../modules/ml-workspace"

  resource_group_name     = azurerm_resource_group.main.name
  location                = azurerm_resource_group.main.location
  environment             = local.environment
  project_name            = local.project_name
  storage_account_id      = module.storage.storage_account_id
  key_vault_id            = module.keyvault.key_vault_id
  application_insights_id = module.monitoring.app_insights_id
  container_registry_id   = module.acr.acr_id
  tags                    = local.common_tags
}

# Azure OpenAI Service
module "openai" {
  source = "../../modules/openai"

  resource_group_name = azurerm_resource_group.main.name
  location            = "eastus" # Azure OpenAI has limited regions
  environment         = local.environment
  project_name        = local.project_name
  tags                = local.common_tags
}

# Monitoring and Observability
module "monitoring" {
  source = "../../modules/monitoring"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  environment         = local.environment
  project_name        = local.project_name
  tags                = local.common_tags
}

# Current Azure client configuration
data "azurerm_client_config" "current" {}

# Outputs
output "resource_group_name" {
  value = azurerm_resource_group.main.name
}

output "aks_cluster_name" {
  value = module.aks.cluster_name
}

output "acr_login_server" {
  value = module.acr.acr_login_server
}

output "key_vault_uri" {
  value = module.keyvault.key_vault_uri
}

output "storage_account_name" {
  value = module.storage.storage_account_name
}

output "ml_workspace_name" {
  value = module.ml_workspace.workspace_name
}

output "openai_endpoint" {
  value     = module.openai.endpoint
  sensitive = true
}

output "app_insights_instrumentation_key" {
  value     = module.monitoring.app_insights_instrumentation_key
  sensitive = true
}

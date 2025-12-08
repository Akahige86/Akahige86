# Development Environment - Foreman/Katello
# This configuration deploys a Foreman/Katello server in Azure for development purposes

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }

  # Backend configuration for state storage
  # Uncomment and configure for team environments
  # backend "azurerm" {
  #   resource_group_name  = "terraform-state-rg"
  #   storage_account_name = "terraformstatestorage"
  #   container_name       = "tfstate"
  #   key                  = "foreman-dev.tfstate"
  # }
}

# Configure Azure Provider
provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }

    key_vault {
      purge_soft_delete_on_destroy = true
      recover_soft_deleted_key_vaults = true
    }

    virtual_machine {
      delete_os_disk_on_deletion     = true
      graceful_shutdown              = false
      skip_shutdown_and_force_delete = false
    }
  }
}

# Get current Azure subscription data
data "azurerm_client_config" "current" {}

# Deploy Foreman/Katello module
module "foreman_dev" {
  source = "../../modules/foreman"

  # Environment
  environment     = "dev"
  resource_prefix = "dev-foreman"

  # Azure Configuration
  cloud_provider = "azure"
  azure_location = var.azure_location
  azure_tenant_id = data.azurerm_client_config.current.tenant_id

  # Network Configuration
  vnet_cidr            = "10.10.0.0/16"
  subnet_cidr          = "10.10.1.0/24"
  admin_source_ip      = var.admin_source_ip
  managed_hosts_cidr   = "10.10.0.0/16"

  # VM Configuration
  vm_size           = "Standard_D4s_v3" # 4 vCPU, 16GB RAM - minimum for dev
  admin_username    = var.admin_username
  ssh_public_key    = var.ssh_public_key

  # Disk Configuration
  os_disk_type       = "StandardSSD_LRS"  # Standard SSD for cost savings in dev
  os_disk_size_gb    = 128
  data_disk_type     = "StandardSSD_LRS"
  data_disk_size_gb  = 300                # Smaller disk for dev

  # RHEL Configuration
  rhel_version = "9-lvm-gen2"

  # Foreman/Katello Configuration
  foreman_version        = var.foreman_version
  katello_version        = var.katello_version
  foreman_fqdn           = var.foreman_fqdn
  foreman_hostname       = "foreman-dev"
  foreman_admin_password = var.foreman_admin_password

  # DNS Configuration
  create_dns_zone = false # Use external DNS in dev
  dns_zone_name   = ""

  # Optional Features
  enable_puppet           = false # Disable Puppet in dev
  enable_ansible          = true
  enable_remote_execution = true
  enable_openscap         = false # Disable OpenSCAP in dev

  # Azure Services
  create_key_vault   = true
  enable_backup      = false # Disable backup in dev for cost savings
  enable_monitoring  = false # Disable monitoring in dev

  # High Availability
  enable_ha = false # Single node in dev

  # Tags
  tags = {
    Environment  = "Development"
    Project      = "Foreman-Katello-Learning"
    ManagedBy    = "Terraform"
    Owner        = var.owner_email
    CostCenter   = "Training"
    Department   = "DevOps"
    Purpose      = "Learning-Platform"
    Automation   = "Ansible"
  }
}

# Outputs
output "foreman_connection_info" {
  description = "Connection information for Foreman server"
  value = {
    public_ip    = module.foreman_dev.foreman_public_ip
    private_ip   = module.foreman_dev.foreman_private_ip
    fqdn         = module.foreman_dev.foreman_fqdn
    web_url      = module.foreman_dev.foreman_url
    api_url      = module.foreman_dev.foreman_api_url
    ssh_command  = module.foreman_dev.ssh_connection_string
  }
  sensitive = false
}

output "post_deployment_steps" {
  description = "Next steps after deployment"
  value       = module.foreman_dev.post_installation_tasks
}

output "ansible_inventory_entry" {
  description = "Ansible inventory entry for this server"
  value       = module.foreman_dev.ansible_inventory
  sensitive   = false
}

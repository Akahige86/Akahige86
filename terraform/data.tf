locals {
  # Common configuration
  common = {
    location = "eastus"
    environment = "dev"
    project     = "akahige"
  }

  # Tags applied to all resources
  common_tags = {
    Environment = local.common.environment
    Project     = local.common.project
    ManagedBy   = "Terraform"
  }

  # Resource Group configuration
  resource_groups = {
    main = {
      name     = "rg-${local.common.project}-${local.common.environment}"
      location = local.common.location
      tags     = local.common_tags
    }
  }

  # Virtual Network configuration
  vnets = {
    main = {
      name                = "vnet-${local.common.project}-${local.common.environment}"
      location            = local.common.location
      resource_group_name = local.resource_groups.main.name
      address_space       = ["10.0.0.0/16"]
      subnets = {
        vm_subnet = {
          name             = "snet-vm"
          address_prefixes = ["10.0.1.0/24"]
        }
        webapp_subnet = {
          name             = "snet-webapp"
          address_prefixes = ["10.0.2.0/24"]
          delegations = [{
            name         = "webapp-delegation"
            service_name = "Microsoft.Web/serverFarms"
            actions      = ["Microsoft.Network/virtualNetworks/subnets/action"]
          }]
        }
        aci_subnet = {
          name             = "snet-aci"
          address_prefixes = ["10.0.3.0/24"]
          delegations = [{
            name         = "aci-delegation"
            service_name = "Microsoft.ContainerInstance/containerGroups"
            actions      = ["Microsoft.Network/virtualNetworks/subnets/action"]
          }]
        }
        sql_subnet = {
          name             = "snet-sql"
          address_prefixes = ["10.0.4.0/24"]
        }
        lb_subnet = {
          name             = "snet-lb"
          address_prefixes = ["10.0.5.0/24"]
        }
      }
      tags = local.common_tags
    }
  }

  # Virtual Machine configuration
  vms = {
    web_vm = {
      name                = "vm-${local.common.project}-web-${local.common.environment}"
      location            = local.common.location
      resource_group_name = local.resource_groups.main.name
      subnet_key          = "vm_subnet"
      vm_size             = "Standard_B2s"
      os_type             = "Linux"
      admin_username      = "azureuser"
      ssh_public_key      = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQC..." # Replace with actual SSH key
      image_publisher     = "Canonical"
      image_offer         = "0001-com-ubuntu-server-jammy"
      image_sku           = "22_04-lts-gen2"
      image_version       = "latest"
      tags                = local.common_tags
    }
  }

  # Load Balancer configuration
  load_balancers = {
    public_lb = {
      name                = "lb-${local.common.project}-${local.common.environment}"
      location            = local.common.location
      resource_group_name = local.resource_groups.main.name
      type                = "public"
      subnet_key          = null
      health_probes = {
        http = {
          name         = "http-probe"
          protocol     = "Http"
          port         = 80
          request_path = "/"
        }
      }
      lb_rules = {
        http = {
          name          = "http-rule"
          protocol      = "Tcp"
          frontend_port = 80
          backend_port  = 80
          probe_key     = "http"
        }
      }
      tags = local.common_tags
    }
  }

  # Web App configuration
  webapps = {
    main = {
      name                = "app-${local.common.project}-${local.common.environment}"
      location            = local.common.location
      resource_group_name = local.resource_groups.main.name
      os_type             = "Linux"
      sku_name            = "B1"
      always_on           = false
      application_stack = {
        node_version = "18-lts"
      }
      app_settings = {
        "ENVIRONMENT" = local.common.environment
      }
      tags = local.common_tags
    }
  }

  # Azure Container Instances configuration
  acis = {
    main = {
      name                = "aci-${local.common.project}-${local.common.environment}"
      location            = local.common.location
      resource_group_name = local.resource_groups.main.name
      os_type             = "Linux"
      dns_name_label      = "${local.common.project}-${local.common.environment}"
      ip_address_type     = "Public"
      containers = {
        app = {
          name   = "app-container"
          image  = "mcr.microsoft.com/azuredocs/aci-helloworld:latest"
          cpu    = 0.5
          memory = 1.5
          ports = [{
            port     = 80
            protocol = "TCP"
          }]
          environment_variables = {
            "ENVIRONMENT" = local.common.environment
          }
        }
      }
      tags = local.common_tags
    }
  }

  # Azure Container Registry configuration
  acrs = {
    main = {
      name                = "acr${local.common.project}${local.common.environment}" # Must be alphanumeric
      location            = local.common.location
      resource_group_name = local.resource_groups.main.name
      sku                 = "Standard"
      admin_enabled       = true
      tags                = local.common_tags
    }
  }

  # Azure SQL configuration
  sql_servers = {
    main = {
      server_name                  = "sql-${local.common.project}-${local.common.environment}"
      location                     = local.common.location
      resource_group_name          = local.resource_groups.main.name
      server_version               = "12.0"
      administrator_login          = "sqladmin"
      administrator_login_password = "P@ssw0rd1234!" # Use Azure Key Vault or variables in production
      minimum_tls_version          = "1.2"
      databases = {
        app_db = {
          name     = "sqldb-app"
          sku_name = "Basic"
        }
      }
      firewall_rules = {
        allow_azure_services = {
          name             = "AllowAzureServices"
          start_ip_address = "0.0.0.0"
          end_ip_address   = "0.0.0.0"
        }
      }
      tags = local.common_tags
    }
  }
}

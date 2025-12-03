# Azure Terraform Infrastructure Project

This Terraform project deploys a complete Azure infrastructure using a data-as-code approach. All configuration parameters are defined in `data.tf` as structured maps, making it easy to manage and modify infrastructure deployments.

## Architecture

The project deploys the following Azure resources:

- **Resource Group**: Container for all Azure resources
- **Virtual Network (VNet)**: Network infrastructure with multiple subnets
- **Virtual Machine (VM)**: Linux or Windows virtual machines
- **Load Balancer**: Public or private load balancer with health probes
- **Web App**: Azure App Service for hosting web applications
- **Azure Container Instances (ACI)**: Serverless container runtime
- **Azure Container Registry (ACR)**: Private container registry
- **Azure SQL Database**: Managed SQL database server and databases

## Project Structure

```
terraform/
├── main.tf                    # Main Terraform configuration
├── data.tf                    # Data-as-code configuration (all parameters)
├── variables.tf               # Variable definitions
├── outputs.tf                 # Output definitions
├── modules/
│   ├── resource-group/        # Resource group module
│   ├── vnet/                  # Virtual network module
│   ├── vm/                    # Virtual machine module
│   ├── load-balancer/         # Load balancer module
│   ├── webapp/                # Web app module
│   ├── aci/                   # Azure Container Instances module
│   ├── acr/                   # Azure Container Registry module
│   └── sql/                   # Azure SQL module
└── environments/              # Environment-specific configurations
```

## Data-as-Code Approach

All infrastructure parameters are defined in `data.tf` using local values organized as maps. This approach provides:

- **Centralized Configuration**: All parameters in one place
- **Type Safety**: Strong typing through Terraform's type system
- **Reusability**: Universal modules can be used with any configuration
- **Version Control**: Infrastructure configuration tracked in Git
- **Easy Modification**: Simple to add, remove, or modify resources

### Example Configuration

```hcl
locals {
  vnets = {
    main = {
      name                = "vnet-example-dev"
      location            = "eastus"
      resource_group_name = "rg-example-dev"
      address_space       = ["10.0.0.0/16"]
      subnets = {
        vm_subnet = {
          name             = "snet-vm"
          address_prefixes = ["10.0.1.0/24"]
        }
      }
      tags = local.common_tags
    }
  }
}
```

## Prerequisites

1. **Azure CLI**: Install and authenticate
   ```bash
   az login
   ```

2. **Terraform**: Version >= 1.0
   ```bash
   terraform --version
   ```

3. **Azure Subscription**: Active Azure subscription with appropriate permissions

## Usage

### Initialize Terraform

```bash
cd terraform
terraform init
```

### Customize Configuration

1. Edit `data.tf` to modify resource configurations
2. Update common settings in the `locals.common` block
3. Modify individual resource configurations as needed

### Important: Update SSH Key

Before deploying, update the SSH public key in `data.tf`:

```hcl
ssh_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQC..." # Replace with your actual SSH key
```

### Important: Secure Passwords

The SQL server password in `data.tf` is hardcoded for demonstration purposes. In production:

1. Use Azure Key Vault
2. Use Terraform variables with sensitive flag
3. Use environment variables

### Plan Deployment

```bash
terraform plan
```

### Deploy Infrastructure

```bash
terraform apply
```

### Destroy Infrastructure

```bash
terraform destroy
```

## Module Documentation

### Resource Group Module

Creates an Azure Resource Group.

**Inputs:**
- `name`: Resource group name
- `location`: Azure region
- `tags`: Resource tags

### VNet Module

Creates a Virtual Network with subnets.

**Inputs:**
- `name`: VNet name
- `location`: Azure region
- `resource_group_name`: Resource group name
- `address_space`: List of address spaces
- `subnets`: Map of subnet configurations
- `tags`: Resource tags

### VM Module

Creates a Linux or Windows Virtual Machine.

**Inputs:**
- `name`: VM name
- `location`: Azure region
- `resource_group_name`: Resource group name
- `subnet_id`: Subnet ID for VM NIC
- `vm_size`: VM size (e.g., Standard_B2s)
- `os_type`: Linux or Windows
- `admin_username`: Admin username
- `ssh_public_key`: SSH public key (Linux only)
- `admin_password`: Admin password (Windows only)
- `image_publisher`, `image_offer`, `image_sku`, `image_version`: Image configuration
- `tags`: Resource tags

### Load Balancer Module

Creates an Azure Load Balancer.

**Inputs:**
- `name`: Load balancer name
- `location`: Azure region
- `resource_group_name`: Resource group name
- `type`: public or private
- `subnet_id`: Subnet ID (for private LB)
- `health_probes`: Map of health probe configurations
- `lb_rules`: Map of load balancer rules
- `tags`: Resource tags

### Web App Module

Creates an Azure App Service Web App.

**Inputs:**
- `name`: Web app name
- `location`: Azure region
- `resource_group_name`: Resource group name
- `os_type`: Linux or Windows
- `sku_name`: App Service plan SKU (e.g., B1)
- `always_on`: Enable always on
- `application_stack`: Application stack configuration
- `app_settings`: Map of app settings
- `tags`: Resource tags

### ACI Module

Creates Azure Container Instances.

**Inputs:**
- `name`: Container group name
- `location`: Azure region
- `resource_group_name`: Resource group name
- `os_type`: Linux or Windows
- `dns_name_label`: DNS name label
- `ip_address_type`: Public or Private
- `containers`: Map of container configurations
- `image_registry_credential`: Registry credentials (optional)
- `tags`: Resource tags

### ACR Module

Creates Azure Container Registry.

**Inputs:**
- `name`: Registry name (must be globally unique)
- `location`: Azure region
- `resource_group_name`: Resource group name
- `sku`: Basic, Standard, or Premium
- `admin_enabled`: Enable admin user
- `georeplications`: List of georeplication configurations
- `network_rule_set`: Network rule configuration
- `tags`: Resource tags

### SQL Module

Creates Azure SQL Server and Databases.

**Inputs:**
- `server_name`: SQL server name
- `location`: Azure region
- `resource_group_name`: Resource group name
- `server_version`: SQL server version
- `administrator_login`: Admin username
- `administrator_login_password`: Admin password (sensitive)
- `minimum_tls_version`: Minimum TLS version
- `databases`: Map of database configurations
- `firewall_rules`: Map of firewall rules
- `virtual_network_rules`: Map of VNet rules
- `tags`: Resource tags

## Outputs

The project outputs useful information about deployed resources:

- Resource group IDs
- VNet and subnet IDs
- VM IDs and private IPs
- Load balancer IDs and IPs
- Web app IDs and URLs
- ACI IDs, IPs, and FQDNs
- ACR IDs and login servers
- SQL server IDs, FQDNs, and database IDs

View outputs:
```bash
terraform output
```

## Adding New Resources

To add new resources using the data-as-code approach:

1. Add configuration to `data.tf`:
   ```hcl
   locals {
     vms = {
       # Existing VMs...
       new_vm = {
         name     = "vm-new"
         location = local.common.location
         # ... other parameters
       }
     }
   }
   ```

2. Run terraform plan/apply:
   ```bash
   terraform plan
   terraform apply
   ```

## Environments

To manage multiple environments (dev, staging, prod):

1. Create environment-specific data files in `environments/`
2. Use Terraform workspaces or separate state files
3. Override `data.tf` values using variables

## Security Considerations

- Store sensitive values in Azure Key Vault
- Use Terraform variables with `sensitive = true`
- Enable network security groups (NSGs)
- Implement least-privilege access
- Enable Azure Security Center
- Use managed identities where possible
- Review firewall rules regularly

## Best Practices

1. **State Management**: Use remote state (Azure Storage Account)
2. **Locking**: Enable state locking to prevent concurrent modifications
3. **Modules**: Keep modules generic and reusable
4. **Versioning**: Pin provider versions
5. **Documentation**: Keep data.tf well-documented
6. **Testing**: Test in dev before applying to production

## Troubleshooting

### Common Issues

1. **Authentication**: Ensure Azure CLI is authenticated
   ```bash
   az account show
   ```

2. **Naming Conflicts**: ACR names must be globally unique

3. **Quota Limits**: Check Azure subscription quotas

4. **Network Issues**: Verify subnet delegations for App Service and ACI

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes to modules or data.tf
4. Test thoroughly
5. Submit a pull request

## License

This project is provided as-is for educational and demonstration purposes.

# Outputs for Foreman/Katello Terraform Module

output "foreman_public_ip" {
  description = "Public IP address of Foreman server"
  value       = var.cloud_provider == "azure" ? azurerm_public_ip.foreman[0].ip_address : null
}

output "foreman_private_ip" {
  description = "Private IP address of Foreman server"
  value       = var.cloud_provider == "azure" ? azurerm_network_interface.foreman[0].private_ip_address : null
}

output "foreman_fqdn" {
  description = "Fully qualified domain name of Foreman server"
  value       = var.foreman_fqdn
}

output "foreman_url" {
  description = "Foreman web interface URL"
  value       = "https://${var.foreman_fqdn}"
}

output "resource_group_name" {
  description = "Azure resource group name"
  value       = var.cloud_provider == "azure" ? azurerm_resource_group.foreman[0].name : null
}

output "vm_id" {
  description = "Virtual machine ID"
  value       = var.cloud_provider == "azure" ? azurerm_linux_virtual_machine.foreman[0].id : null
}

output "vm_name" {
  description = "Virtual machine name"
  value       = var.cloud_provider == "azure" ? azurerm_linux_virtual_machine.foreman[0].name : null
}

output "network_security_group_id" {
  description = "Network security group ID"
  value       = var.cloud_provider == "azure" ? azurerm_network_security_group.foreman[0].id : null
}

output "key_vault_id" {
  description = "Azure Key Vault ID"
  value       = var.cloud_provider == "azure" && var.create_key_vault ? azurerm_key_vault.foreman[0].id : null
}

output "key_vault_uri" {
  description = "Azure Key Vault URI"
  value       = var.cloud_provider == "azure" && var.create_key_vault ? azurerm_key_vault.foreman[0].vault_uri : null
}

output "data_disk_id" {
  description = "Data disk ID"
  value       = var.cloud_provider == "azure" ? azurerm_managed_disk.foreman_data[0].id : null
}

output "dns_zone_id" {
  description = "Azure DNS Zone ID"
  value       = var.cloud_provider == "azure" && var.create_dns_zone ? azurerm_dns_zone.foreman[0].id : null
}

output "dns_zone_name_servers" {
  description = "DNS zone name servers"
  value       = var.cloud_provider == "azure" && var.create_dns_zone ? azurerm_dns_zone.foreman[0].name_servers : null
}

output "ssh_connection_string" {
  description = "SSH connection string"
  value       = var.cloud_provider == "azure" ? "ssh ${var.admin_username}@${azurerm_public_ip.foreman[0].ip_address}" : null
}

output "foreman_api_url" {
  description = "Foreman API URL"
  value       = "https://${var.foreman_fqdn}/api"
}

output "katello_api_url" {
  description = "Katello API URL"
  value       = "https://${var.foreman_fqdn}/katello/api"
}

# Output for Ansible inventory generation
output "ansible_inventory" {
  description = "Ansible inventory configuration"
  value = var.cloud_provider == "azure" ? {
    foreman_server = {
      ansible_host             = azurerm_public_ip.foreman[0].ip_address
      ansible_user             = var.admin_username
      ansible_ssh_private_key  = "~/.ssh/id_rsa"
      foreman_url              = "https://${var.foreman_fqdn}"
      foreman_validate_certs   = false
      foreman_server_url       = "https://${var.foreman_fqdn}"
      katello_enabled          = true
    }
  } : null
}

# Installation commands
output "installation_status" {
  description = "Commands to check installation status"
  value = <<-EOT
    # SSH to the server:
    ${var.cloud_provider == "azure" ? "ssh ${var.admin_username}@${azurerm_public_ip.foreman[0].ip_address}" : "N/A"}

    # Check installation logs:
    sudo tail -f /var/log/foreman-installer/foreman-installer.log

    # Check Foreman services:
    sudo systemctl status foreman
    sudo systemctl status dynflowd
    sudo systemctl status pulpcore-worker@*
    sudo systemctl status pulpcore-content
    sudo systemctl status pulpcore-api

    # Access Foreman:
    URL: https://${var.foreman_fqdn}
    Username: admin
    Password: (stored in Azure Key Vault)
  EOT
}

# Post-installation tasks
output "post_installation_tasks" {
  description = "Post-installation tasks to perform"
  value = <<-EOT
    1. Wait for cloud-init to complete:
       cloud-init status --wait

    2. Run Foreman installer (if not auto-installed):
       sudo foreman-installer --scenario katello

    3. Verify installation:
       hammer ping

    4. Set admin password (if needed):
       sudo foreman-rake permissions:reset password=YourSecurePassword

    5. Configure DNS:
       - Update your DNS to point ${var.foreman_fqdn} to ${var.cloud_provider == "azure" ? azurerm_public_ip.foreman[0].ip_address : "N/A"}
       ${var.cloud_provider == "azure" && var.create_dns_zone ? "- Or update nameservers to: ${join(", ", azurerm_dns_zone.foreman[0].name_servers)}" : ""}

    6. Upload manifest (Red Hat subscription):
       - Download from https://access.redhat.com
       - Upload via UI or CLI: hammer subscription upload --file manifest.zip --organization "Default Organization"

    7. Run Ansible playbooks to configure Foreman:
       cd ansible && ansible-playbook -i inventory/production.yml playbooks/configure_foreman.yml
  EOT
}

# Configuration summary
output "configuration_summary" {
  description = "Configuration summary"
  value = {
    environment             = var.environment
    foreman_version         = var.foreman_version
    katello_version         = var.katello_version
    rhel_version            = var.rhel_version
    vm_size                 = var.vm_size
    data_disk_size_gb       = var.data_disk_size_gb
    enable_puppet           = var.enable_puppet
    enable_ansible          = var.enable_ansible
    enable_remote_execution = var.enable_remote_execution
    enable_openscap         = var.enable_openscap
    enable_ha               = var.enable_ha
    enable_backup           = var.enable_backup
  }
}

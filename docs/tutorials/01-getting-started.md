# Getting Started with Foreman/Katello Automation

## Introduction

This tutorial guides you through deploying and configuring a complete Foreman/Katello environment using Infrastructure as Code (IaC) principles.

## What You'll Learn

- How to deploy Foreman/Katello infrastructure with Terraform
- How to configure Foreman/Katello using Ansible
- Understanding the Foreman/Katello API
- Implementing GitOps workflows
- Best practices for production deployments

## Prerequisites

### Required Tools

Install the following tools on your workstation:

```bash
# macOS
brew install ansible terraform azure-cli git

# Linux (Ubuntu/Debian)
sudo apt-get update
sudo apt-get install -y ansible terraform git

# Install Azure CLI
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

# Verify installations
ansible --version  # Should be 2.15+
terraform --version  # Should be 1.5+
az --version
```

### Required Accounts

1. **Azure Account**: For infrastructure deployment
   - Free trial: https://azure.microsoft.com/free
   - $200 credit for new users

2. **Red Hat Account**: For Red Hat Enterprise Linux and subscriptions
   - Developer subscription (free): https://developers.redhat.com

### Required Knowledge

**Minimum:**
- Basic Linux command line
- Understanding of SSH and networking
- Git basics

**Recommended:**
- YAML syntax
- Infrastructure as Code concepts
- REST APIs

## Step 1: Clone the Repository

```bash
# Clone the project
git clone https://github.com/your-org/foreman-katello-automation.git
cd foreman-katello-automation

# Explore the structure
tree -L 2
```

## Step 2: Set Up Environment Variables

Create a `.env` file (never commit this!):

```bash
# Copy the example
cp .env.example .env

# Edit with your credentials
vim .env
```

Add your credentials:

```bash
# Azure Configuration
export ARM_SUBSCRIPTION_ID="your-subscription-id"
export ARM_TENANT_ID="your-tenant-id"
export ARM_CLIENT_ID="your-client-id"
export ARM_CLIENT_SECRET="your-client-secret"

# Foreman Configuration
export FOREMAN_URL="https://foreman-dev.yourdomain.com"
export FOREMAN_USERNAME="admin"
export FOREMAN_PASSWORD="your-secure-password"

# SSH Configuration
export TF_VAR_ssh_public_key="$(cat ~/.ssh/id_rsa.pub)"
export TF_VAR_foreman_fqdn="foreman-dev.yourdomain.com"
export TF_VAR_foreman_admin_password="your-secure-password"
```

Load the environment:

```bash
source .env
```

## Step 3: Deploy Infrastructure with Terraform

### 3.1 Initialize Terraform

```bash
cd terraform/environments/dev
terraform init
```

**What this does:**
- Downloads Azure provider plugins
- Initializes the backend for state storage
- Prepares the working directory

### 3.2 Review the Deployment Plan

```bash
terraform plan
```

**Expected output:**
```
Plan: 15 to add, 0 to change, 0 to destroy.
```

**What will be created:**
1. Resource Group
2. Virtual Network and Subnet
3. Network Security Group with firewall rules
4. Public IP address
5. Virtual Machine (RHEL 9)
6. Managed Disks (OS + Data)
7. Azure Key Vault for secrets
8. (Optional) DNS Zone

### 3.3 Apply the Configuration

```bash
terraform apply
```

Type `yes` when prompted.

**Duration:** 5-10 minutes

**Cost:** ~$100-150/month for dev environment

### 3.4 Capture Outputs

```bash
# Save connection info
terraform output -json > ../../../foreman-connection-info.json

# Get the public IP
export FOREMAN_IP=$(terraform output -raw foreman_public_ip)
echo "Foreman IP: $FOREMAN_IP"
```

## Step 4: Wait for Foreman Installation

SSH to the server and monitor installation:

```bash
# SSH to the server
ssh foremanadmin@$FOREMAN_IP

# Check cloud-init status
cloud-init status --wait

# Run the Foreman installer
sudo /root/foreman-installer.sh
```

**Duration:** 20-30 minutes

**Monitor progress:**
```bash
sudo tail -f /var/log/foreman-installer/foreman-installer.log
```

**Expected final output:**
```
Success!
  * Foreman is running at https://foreman-dev.yourdomain.com
    Initial credentials are admin / <your-password>
  * Foreman Proxy is running at https://foreman-dev.yourdomain.com:9090
```

## Step 5: Verify Foreman Installation

### 5.1 Via Web Interface

1. Open browser: `https://foreman-dev.yourdomain.com`
2. Accept self-signed certificate warning
3. Login with: `admin` / `<your-password>`
4. Explore the dashboard

### 5.2 Via API

```bash
# Test API connectivity
curl -k -u admin:password https://$FOREMAN_IP/api/status | jq

# Expected output:
{
  "result": "ok",
  "status": 200,
  "version": "3.9.0",
  "api_version": 2
}
```

### 5.3 Via Hammer CLI

```bash
# SSH to server
ssh foremanadmin@$FOREMAN_IP

# Run hammer ping
hammer ping

# Expected output:
foreman:
    Status:          ok
candlepin:
    Status:          ok
pulp3:
    Status:          ok
```

## Step 6: Configure Foreman with Ansible

Now we'll use Ansible to configure Foreman/Katello with organizations, lifecycle environments, and more.

### 6.1 Install Ansible Dependencies

```bash
# On your workstation
cd ../../../ansible
ansible-galaxy collection install -r requirements.yml
```

### 6.2 Update Inventory

Edit `inventory/dev.yml`:

```yaml
foreman_servers:
  hosts:
    foreman-dev:
      ansible_host: "{{ lookup('env', 'FOREMAN_IP') }}"
      foreman_server_url: "https://{{ lookup('env', 'FOREMAN_IP') }}"
```

### 6.3 Test Connectivity

```bash
ansible -i inventory/dev.yml foreman_servers -m ping
```

### 6.4 Run Configuration Playbook

```bash
# Dry run (check mode)
ansible-playbook -i inventory/dev.yml playbooks/configure_foreman.yml --check

# Apply configuration
ansible-playbook -i inventory/dev.yml playbooks/configure_foreman.yml
```

**Duration:** 5-10 minutes

**What this configures:**
1. ✓ Organizations
2. ✓ Lifecycle Environments (Dev, QA, Staging, Prod)
3. ✓ Content Views
4. ✓ Activation Keys
5. ✓ Host Groups

## Step 7: Verify Configuration

### 7.1 Run API Tests

```bash
cd ../../tests/api
ansible-playbook test_foreman_api.yml
```

**Expected:** All 15 tests pass ✓

### 7.2 Check via Web UI

Navigate to each section in Foreman:

1. **Content** → **Lifecycle Environments**
   - Should see: Library, Development, QA, Staging, Production

2. **Content** → **Content Views**
   - Should see configured content views

3. **Content** → **Activation Keys**
   - Should see keys for each environment

## Step 8: Upload Red Hat Subscription Manifest

### 8.1 Download Manifest

1. Go to https://access.redhat.com
2. Navigate to **Subscriptions** → **Manifests**
3. Create new manifest
4. Add subscriptions
5. Download manifest ZIP file

### 8.2 Upload to Foreman

**Via Web UI:**
1. Content → Red Hat Subscriptions
2. Manage Manifest
3. Choose File → Upload

**Via Ansible:**
```bash
ansible-playbook -i inventory/dev.yml playbooks/configure_foreman.yml \
  --tags manifest \
  -e "manifest_file_path=~/Downloads/manifest.zip"
```

## Step 9: Sync Repositories

### 9.1 Enable Red Hat Repositories

In Foreman web UI:
1. Content → Red Hat Repositories
2. Select repositories:
   - Red Hat Enterprise Linux 9 BaseOS
   - Red Hat Enterprise Linux 9 AppStream
3. Click "Enable Selected Repositories"

### 9.2 Trigger Synchronization

**Via Web UI:**
1. Content → Products
2. Select "Red Hat Enterprise Linux"
3. Click "Sync Now"

**Via Ansible:**
```bash
ansible-playbook -i inventory/dev.yml playbooks/configure_foreman.yml --tags sync
```

**Duration:** 1-4 hours depending on content

## Step 10: Publish and Promote Content Views

### 10.1 Publish Content View

```bash
# Via Hammer CLI on Foreman server
hammer content-view publish \
  --name "RHEL9-Complete" \
  --organization "Default Organization"
```

### 10.2 Promote to Development

```bash
hammer content-view version promote \
  --content-view "RHEL9-Complete" \
  --organization "Default Organization" \
  --to-lifecycle-environment "Development"
```

## What's Next?

You now have a fully functional Foreman/Katello environment! Next steps:

1. **[Register Your First Host](02-register-host.md)** - Add servers to Foreman
2. **[Content Management Deep Dive](03-content-management.md)** - Master content views
3. **[Host Provisioning](04-host-provisioning.md)** - Deploy new servers
4. **[CI/CD Integration](05-cicd-integration.md)** - Automate deployments

## Troubleshooting

### Issue: Terraform fails with authentication error

**Solution:**
```bash
# Login to Azure
az login

# Verify subscription
az account show
```

### Issue: Ansible can't connect to Foreman

**Solution:**
```bash
# Verify Foreman is running
systemctl status foreman

# Check firewall
sudo firewall-cmd --list-all

# Test API
curl -k https://$FOREMAN_IP/api/status
```

### Issue: Repository sync fails

**Solution:**
```bash
# Check Pulp services
systemctl status pulpcore-api
systemctl status pulpcore-content
systemctl status pulpcore-worker@*

# Check disk space
df -h
```

### Issue: Content view publish fails

**Solution:**
```bash
# Check logs
tail -f /var/log/foreman/production.log

# Verify repositories are synced
hammer repository list
```

## Key Concepts Review

### Infrastructure as Code (IaC)
- **Terraform**: Provisions the infrastructure (VM, network, storage)
- **Ansible**: Configures the software (Foreman settings, content)
- **Git**: Version control for all configuration

### GitOps Workflow
1. Make changes in Git
2. CI/CD validates changes
3. Automated deployment to environment
4. Audit trail in Git history

### Foreman/Katello Hierarchy
```
Organization
  └─ Lifecycle Environments
       └─ Content Views
            └─ Repositories
                 └─ Packages
```

### Content Promotion Path
```
Library → Dev → QA → Staging → Production
```

## Cost Optimization

**Development Environment:**
- Use Standard SSD instead of Premium SSD
- Shut down VM when not in use
- Use smaller VM size

**Estimated Monthly Costs:**
- Dev: $100-150
- Staging: $200-300
- Production: $500-1000+

## Security Best Practices

1. **Never commit secrets** to Git
2. **Use Azure Key Vault** for passwords
3. **Enable valid SSL certificates** in production
4. **Restrict network access** (NSG rules)
5. **Enable Azure Backup** for production
6. **Regular security updates**

## Support

- **Documentation**: `docs/` directory
- **API Reference**: https://foreman.example.com/apidoc
- **Community**: https://community.theforeman.org
- **Red Hat Support**: https://access.redhat.com/support

## Summary

Congratulations! You've successfully:

✅ Deployed Foreman/Katello infrastructure with Terraform
✅ Configured Foreman/Katello with Ansible
✅ Implemented GitOps workflows
✅ Learned Foreman/Katello concepts
✅ Set up a production-ready content management system

This project demonstrates enterprise-grade DevOps skills that employers value highly.

## Next Tutorial

Continue to **[Foreman/Katello Core Concepts](02-foreman-concepts.md)** for a deep dive into how everything works together.

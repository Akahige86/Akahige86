#!/bin/bash
# Workstation Setup Script
# This script installs all required tools for working with this project

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║   Foreman/Katello Automation - Workstation Setup         ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# Detect OS
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    OS="linux"
    if [ -f /etc/debian_version ]; then
        DISTRO="debian"
    elif [ -f /etc/redhat-release ]; then
        DISTRO="redhat"
    fi
elif [[ "$OSTYPE" == "darwin"* ]]; then
    OS="macos"
fi

echo -e "${YELLOW}Detected OS: $OS${NC}"

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to install packages
install_package() {
    local package=$1
    echo -e "${YELLOW}Installing $package...${NC}"

    if [[ "$OS" == "macos" ]]; then
        brew install "$package"
    elif [[ "$DISTRO" == "debian" ]]; then
        sudo apt-get install -y "$package"
    elif [[ "$DISTRO" == "redhat" ]]; then
        sudo dnf install -y "$package"
    fi
}

# 1. Install Python 3
echo -e "\n${GREEN}[1/7] Checking Python 3...${NC}"
if command_exists python3; then
    PYTHON_VERSION=$(python3 --version | cut -d' ' -f2)
    echo -e "${GREEN}✓ Python $PYTHON_VERSION already installed${NC}"
else
    install_package python3
fi

# 2. Install pip
echo -e "\n${GREEN}[2/7] Checking pip...${NC}"
if command_exists pip3; then
    echo -e "${GREEN}✓ pip already installed${NC}"
else
    if [[ "$OS" == "linux" ]]; then
        install_package python3-pip
    fi
fi

# 3. Install Ansible
echo -e "\n${GREEN}[3/7] Checking Ansible...${NC}"
if command_exists ansible; then
    ANSIBLE_VERSION=$(ansible --version | head -1 | cut -d' ' -f3 | cut -d']' -f1)
    echo -e "${GREEN}✓ Ansible $ANSIBLE_VERSION already installed${NC}"
else
    echo -e "${YELLOW}Installing Ansible...${NC}"
    pip3 install --user ansible
    export PATH="$HOME/.local/bin:$PATH"
fi

# 4. Install Terraform
echo -e "\n${GREEN}[4/7] Checking Terraform...${NC}"
if command_exists terraform; then
    TERRAFORM_VERSION=$(terraform version | head -1 | cut -d'v' -f2)
    echo -e "${GREEN}✓ Terraform $TERRAFORM_VERSION already installed${NC}"
else
    echo -e "${YELLOW}Installing Terraform...${NC}"
    if [[ "$OS" == "macos" ]]; then
        brew tap hashicorp/tap
        brew install hashicorp/tap/terraform
    elif [[ "$OS" == "linux" ]]; then
        wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
        echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
        sudo apt-get update && sudo apt-get install terraform
    fi
fi

# 5. Install Azure CLI
echo -e "\n${GREEN}[5/7] Checking Azure CLI...${NC}"
if command_exists az; then
    AZ_VERSION=$(az version --query '"azure-cli"' -o tsv 2>/dev/null || echo "unknown")
    echo -e "${GREEN}✓ Azure CLI $AZ_VERSION already installed${NC}"
else
    echo -e "${YELLOW}Installing Azure CLI...${NC}"
    if [[ "$OS" == "macos" ]]; then
        brew install azure-cli
    elif [[ "$DISTRO" == "debian" ]]; then
        curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
    elif [[ "$DISTRO" == "redhat" ]]; then
        sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
        sudo dnf install -y azure-cli
    fi
fi

# 6. Install Git
echo -e "\n${GREEN}[6/7] Checking Git...${NC}"
if command_exists git; then
    GIT_VERSION=$(git --version | cut -d' ' -f3)
    echo -e "${GREEN}✓ Git $GIT_VERSION already installed${NC}"
else
    install_package git
fi

# 7. Install additional tools
echo -e "\n${GREEN}[7/7] Installing additional tools...${NC}"

# jq for JSON parsing
if ! command_exists jq; then
    install_package jq
fi

# yamllint for YAML validation
if ! pip3 list | grep -q yamllint; then
    pip3 install --user yamllint
fi

# ansible-lint for Ansible best practices
if ! pip3 list | grep -q ansible-lint; then
    pip3 install --user ansible-lint
fi

# Install Ansible collections
echo -e "\n${GREEN}Installing Ansible collections...${NC}"
cd "$(dirname "$0")/../ansible"
ansible-galaxy collection install -r requirements.yml

# Create necessary directories
echo -e "\n${GREEN}Creating project directories...${NC}"
mkdir -p ~/.ssh
mkdir -p ~/foreman-automation/logs
mkdir -p ~/foreman-automation/cache

# Generate SSH key if not exists
if [ ! -f ~/.ssh/id_rsa ]; then
    echo -e "${YELLOW}Generating SSH key...${NC}"
    ssh-keygen -t rsa -b 4096 -C "foreman-automation" -f ~/.ssh/id_rsa -N ""
    echo -e "${GREEN}✓ SSH key generated${NC}"
fi

# Create .env template if not exists
if [ ! -f "$(dirname "$0")/../.env" ]; then
    echo -e "${YELLOW}Creating .env template...${NC}"
    cat > "$(dirname "$0")/../.env" << 'ENVEOF'
# Azure Configuration
export ARM_SUBSCRIPTION_ID="your-subscription-id"
export ARM_TENANT_ID="your-tenant-id"
export ARM_CLIENT_ID="your-client-id"
export ARM_CLIENT_SECRET="your-client-secret"

# Foreman Configuration
export FOREMAN_URL="https://foreman-dev.yourdomain.com"
export FOREMAN_USERNAME="admin"
export FOREMAN_PASSWORD="your-secure-password"

# Terraform Variables
export TF_VAR_ssh_public_key="$(cat ~/.ssh/id_rsa.pub)"
export TF_VAR_foreman_fqdn="foreman-dev.yourdomain.com"
export TF_VAR_foreman_admin_password="your-secure-password"
export TF_VAR_admin_source_ip="$(curl -s ifconfig.me)/32"
ENVEOF
    echo -e "${GREEN}✓ .env template created - EDIT THIS FILE with your credentials${NC}"
fi

# Update PATH in shell profile
SHELL_PROFILE=""
if [[ "$SHELL" == *"zsh"* ]]; then
    SHELL_PROFILE="$HOME/.zshrc"
elif [[ "$SHELL" == *"bash"* ]]; then
    SHELL_PROFILE="$HOME/.bashrc"
fi

if [ -n "$SHELL_PROFILE" ]; then
    if ! grep -q ".local/bin" "$SHELL_PROFILE" 2>/dev/null; then
        echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$SHELL_PROFILE"
        echo -e "${GREEN}✓ Updated PATH in $SHELL_PROFILE${NC}"
    fi
fi

# Summary
echo -e "\n${GREEN}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║   Setup Complete!                                         ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

echo -e "${GREEN}Installed Tools:${NC}"
echo "  ✓ Python $(python3 --version 2>&1 | cut -d' ' -f2)"
echo "  ✓ Ansible $(ansible --version 2>&1 | head -1 | awk '{print $3}')"
echo "  ✓ Terraform $(terraform version 2>&1 | head -1 | awk '{print $2}')"
echo "  ✓ Azure CLI $(az version --query '"azure-cli"' -o tsv 2>/dev/null || echo 'installed')"
echo "  ✓ Git $(git --version 2>&1 | awk '{print $3}')"
echo "  ✓ jq $(jq --version 2>&1)"

echo -e "\n${YELLOW}Next Steps:${NC}"
echo "  1. Edit .env file with your credentials"
echo "     vim .env"
echo ""
echo "  2. Source the environment variables"
echo "     source .env"
echo ""
echo "  3. Login to Azure"
echo "     az login"
echo ""
echo "  4. Deploy infrastructure"
echo "     cd terraform/environments/dev"
echo "     terraform init"
echo "     terraform plan"
echo "     terraform apply"
echo ""
echo "  5. Configure Foreman"
echo "     cd ansible"
echo "     ansible-playbook -i inventory/dev.yml playbooks/configure_foreman.yml"
echo ""
echo -e "${GREEN}For detailed instructions, see: docs/tutorials/01-getting-started.md${NC}"

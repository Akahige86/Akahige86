#!/bin/bash
set -e

# Cleanup Script - Remove all Azure resources

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_info "Agricultural MLOps Platform - Cleanup"
echo ""

log_warn "This will DELETE all resources created by this platform!"
log_warn "This action CANNOT be undone!"
echo ""

read -p "Are you sure you want to continue? Type 'DELETE' to confirm: " confirm

if [ "$confirm" != "DELETE" ]; then
    log_info "Cleanup cancelled"
    exit 0
fi

log_info "Starting cleanup..."

# Method 1: Terraform destroy
cd terraform/environments/dev

log_info "Destroying infrastructure via Terraform..."
terraform destroy -auto-approve

cd ../../..

# Method 2: Delete resource groups (backup)
log_info "Deleting resource groups..."

RESOURCE_GROUPS=(
    "rg-agri-mlops-dev"
    "rg-terraform-state"
)

for rg in "${RESOURCE_GROUPS[@]}"; do
    if az group show --name $rg &> /dev/null; then
        log_info "Deleting resource group: $rg"
        az group delete --name $rg --yes --no-wait
    fi
done

log_info "Cleanup initiated! Resources are being deleted in the background."
log_info "This may take 10-15 minutes to complete."
log_info "Check status: az group list --output table"

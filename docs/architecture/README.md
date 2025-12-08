# Architecture Documentation

## Overview

This document describes the architecture, design patterns, and technical decisions behind the Foreman/Katello automation project.

## Table of Contents

1. [System Architecture](#system-architecture)
2. [Design Patterns](#design-patterns)
3. [Component Breakdown](#component-breakdown)
4. [Data Flow](#data-flow)
5. [Security Architecture](#security-architecture)
6. [High Availability Design](#high-availability-design)
7. [Disaster Recovery](#disaster-recovery)
8. [Scalability Considerations](#scalability-considerations)

---

## System Architecture

### High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         Developer Workstation                    │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐       │
│  │   Git    │  │ Terraform│  │  Ansible │  │  Azure   │       │
│  │  Client  │  │   CLI    │  │   CLI    │  │   CLI    │       │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘  └────┬─────┘       │
└───────┼─────────────┼─────────────┼─────────────┼──────────────┘
        │             │             │             │
        ▼             ▼             ▼             ▼
┌─────────────────────────────────────────────────────────────────┐
│                         GitHub Repository                        │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  Infrastructure as Code (IaC) & Configuration as Code    │   │
│  │  • Terraform modules (infrastructure)                    │   │
│  │  • Ansible playbooks (configuration)                     │   │
│  │  • Documentation & tests                                 │   │
│  └────────────────────────┬─────────────────────────────────┘   │
└───────────────────────────┼─────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                      GitHub Actions CI/CD                        │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐       │
│  │ Validate │→│  Test    │→│  Build   │→│  Deploy  │       │
│  │ Syntax   │  │ Lint     │  │ Plan     │  │ Apply    │       │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘       │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                        Azure Cloud Platform                      │
│                                                                  │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │                    Virtual Network (10.0.0.0/16)          │  │
│  │  ┌─────────────────────────────────────────────────────┐  │  │
│  │  │            Management Subnet (10.0.1.0/24)          │  │  │
│  │  │                                                      │  │  │
│  │  │  ┌───────────────────────────────────────────────┐  │  │  │
│  │  │  │   Foreman/Katello VM (RHEL 9)                │  │  │  │
│  │  │  │   ┌──────────────┐  ┌──────────────┐        │  │  │  │
│  │  │  │   │   Foreman    │  │   Katello    │        │  │  │  │
│  │  │  │   │   (Core)     │  │   (Plugin)   │        │  │  │  │
│  │  │  │   └──────┬───────┘  └──────┬───────┘        │  │  │  │
│  │  │  │          │                 │                 │  │  │  │
│  │  │  │   ┌──────▼─────────────────▼───────┐        │  │  │  │
│  │  │  │   │      PostgreSQL Database        │        │  │  │  │
│  │  │  │   └─────────────────────────────────┘        │  │  │  │
│  │  │  │          │                                    │  │  │  │
│  │  │  │   ┌──────▼─────────────────────────┐        │  │  │  │
│  │  │  │   │    Pulp Content Management     │        │  │  │  │
│  │  │  │   │    (Repositories & Content)    │        │  │  │  │
│  │  │  │   └─────────────────────────────────┘        │  │  │  │
│  │  │  └───────────────────────────────────────────────┘  │  │  │
│  │  └─────────────────────────────────────────────────────┘  │  │
│  └───────────────────────────────────────────────────────────┘  │
│                                                                  │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │                Additional Azure Services                   │  │
│  │  • Network Security Group (Firewall rules)                │  │
│  │  • Azure Key Vault (Secrets management)                   │  │
│  │  • Azure Backup (VM backups)                              │  │
│  │  • Azure Monitor (Logging & metrics)                      │  │
│  │  • Azure DNS (Optional)                                   │  │
│  └───────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                      Managed Hosts (Clients)                     │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐       │
│  │  RHEL    │  │  RHEL    │  │  RHEL    │  │  RHEL    │       │
│  │  Dev     │  │   QA     │  │ Staging  │  │   Prod   │       │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘       │
└─────────────────────────────────────────────────────────────────┘
```

### Component Responsibilities

| Component | Responsibility | Technology |
|-----------|----------------|------------|
| **Git Repository** | Version control for IaC | GitHub |
| **Terraform** | Infrastructure provisioning | HashiCorp Terraform |
| **Ansible** | Configuration management | Red Hat Ansible |
| **CI/CD Pipeline** | Automated testing & deployment | GitHub Actions |
| **Foreman** | Provisioning & lifecycle management | The Foreman |
| **Katello** | Content & subscription management | Katello Plugin |
| **PostgreSQL** | Database for Foreman/Katello | PostgreSQL 13+ |
| **Pulp** | Content repository management | Pulp 3 |
| **Azure** | Cloud infrastructure platform | Microsoft Azure |

---

## Design Patterns

This project implements several industry-standard design patterns:

### 1. **GitOps Pattern**

**Description**: All infrastructure and configuration defined as code in Git, with automated deployment pipelines.

**Implementation**:
- Infrastructure defined in Terraform (`.tf` files)
- Configuration defined in Ansible (`.yml` files)
- All changes reviewed via Pull Requests
- CI/CD automatically applies approved changes

**Benefits**:
- Complete audit trail (Git history)
- Easy rollback (`git revert`)
- Disaster recovery (rebuild from Git)
- Team collaboration (code reviews)

### 2. **Infrastructure as Code (IaC) Pattern**

**Description**: Infrastructure provisioned declaratively through code rather than manual processes.

**Implementation**:
```hcl
# Terraform declares desired state
resource "azurerm_virtual_machine" "foreman" {
  name     = "foreman-vm"
  size     = "Standard_D4s_v3"
  # ... configuration ...
}
```

**Benefits**:
- Reproducible infrastructure
- Version controlled
- Testable before deployment
- Self-documenting

### 3. **Configuration as Code Pattern**

**Description**: System configuration managed through declarative code files.

**Implementation**:
```yaml
# Ansible declares desired configuration
foreman_organizations:
  - name: "Production"
    state: present
```

**Benefits**:
- Idempotent operations
- Consistent across environments
- Peer-reviewed changes
- Automated compliance

### 4. **Immutable Infrastructure Pattern**

**Description**: Servers are never updated in-place; instead, new servers are deployed with updated configuration.

**Implementation**:
- Content views are versioned and immutable
- Servers provisioned from templates
- Updates = new content view version + redeploy
- No manual server changes

**Benefits**:
- Consistent deployments
- Easy rollback
- Reduced configuration drift
- Improved reliability

### 5. **Progressive Delivery Pattern**

**Description**: Changes flow through multiple environments with increasing production-likeness.

**Implementation**:
```
Library → Dev → QA → Staging → Production
```

**Benefits**:
- Early detection of issues
- Lower risk to production
- Controlled rollout
- Easy rollback at each stage

### 6. **Separation of Concerns Pattern**

**Description**: Different aspects of the system are managed independently.

**Implementation**:
- **Terraform**: Infrastructure (VMs, networks, storage)
- **Ansible**: Configuration (Foreman settings, users, content)
- **Foreman**: Host lifecycle (provisioning, patching)
- **Katello**: Content management (repos, subscriptions)

**Benefits**:
- Clear responsibilities
- Easier troubleshooting
- Independent testing
- Modular design

### 7. **Defense in Depth (Security) Pattern**

**Description**: Multiple layers of security controls.

**Implementation**:
- **Network**: NSG rules, firewall
- **Authentication**: RBAC, SSH keys, MFA
- **Encryption**: TLS, encrypted disks, Key Vault
- **Auditing**: Logs, monitoring, change tracking
- **Compliance**: OpenSCAP policies

**Benefits**:
- Multiple failure points required for breach
- Compliance with security standards
- Detailed audit trail
- Reduced attack surface

### 8. **Microservices Architecture Pattern** (Within Foreman/Katello)

**Description**: Foreman/Katello is composed of independent services.

**Implementation**:
- **Foreman Core**: Web UI, provisioning logic
- **Katello Plugin**: Content management
- **Candlepin**: Subscription management
- **Pulp**: Repository synchronization
- **PostgreSQL**: Data persistence
- **Redis**: Caching and message queue

**Benefits**:
- Independent scaling
- Service isolation
- Easier updates
- Better resource utilization

---

## Component Breakdown

### Terraform Layer

**Purpose**: Provision cloud infrastructure

**Structure**:
```
terraform/
├── modules/
│   └── foreman/          # Reusable Foreman infrastructure module
│       ├── main.tf       # Resource definitions
│       ├── variables.tf  # Input parameters
│       ├── outputs.tf    # Return values
│       └── templates/    # Cloud-init scripts
└── environments/
    ├── dev/              # Dev environment configuration
    ├── staging/          # Staging environment
    └── prod/             # Production environment
```

**Key Resources Created**:
1. Resource Group
2. Virtual Network & Subnet
3. Network Security Group
4. Public IP Address
5. Virtual Machine (RHEL 9)
6. Managed Disks (OS + Data)
7. Azure Key Vault
8. (Optional) DNS Zone

### Ansible Layer

**Purpose**: Configure Foreman/Katello and manage content

**Structure**:
```
ansible/
├── roles/                    # Modular, reusable components
│   ├── foreman_organization/
│   ├── foreman_lifecycle/
│   ├── foreman_content_view/
│   └── foreman_activation_key/
├── playbooks/                # Orchestration scripts
│   ├── configure_foreman.yml
│   └── sync_content.yml
├── inventory/                # Environment definitions
│   ├── dev.yml
│   └── prod.yml
└── group_vars/               # Configuration variables
    └── all.yml
```

**Key Operations**:
1. Create organizations and locations
2. Set up lifecycle environments
3. Configure content views
4. Create activation keys
5. Manage users and roles
6. Sync repositories

### Foreman/Katello Application

**Architecture**:
```
┌─────────────────────────────────────────────────────────┐
│                     Web Tier                            │
│  • Nginx/Apache (Reverse proxy)                        │
│  • Rails Application (Foreman Core)                    │
│  • RESTful API                                         │
└─────────────────┬───────────────────────────────────────┘
                  │
┌─────────────────▼───────────────────────────────────────┐
│                  Application Tier                       │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │
│  │   Foreman    │  │   Katello    │  │  Candlepin   │ │
│  │   Services   │  │   Services   │  │  (Subscr.)   │ │
│  └──────────────┘  └──────────────┘  └──────────────┘ │
│  ┌──────────────┐  ┌──────────────┐                   │
│  │     Pulp     │  │   DynFlow    │                   │
│  │   (Content)  │  │  (Job Queue) │                   │
│  └──────────────┘  └──────────────┘                   │
└─────────────────┬───────────────────────────────────────┘
                  │
┌─────────────────▼───────────────────────────────────────┐
│                   Data Tier                             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │
│  │  PostgreSQL  │  │    Redis     │  │    Pulp      │ │
│  │  (Metadata)  │  │   (Cache)    │  │  (Content)   │ │
│  └──────────────┘  └──────────────┘  └──────────────┘ │
└─────────────────────────────────────────────────────────┘
```

---

## Data Flow

### Content Synchronization Flow

```
1. Red Hat CDN / Upstream Repo
         ↓
2. Pulp synchronizes content
         ↓
3. Content appears in Library environment
         ↓
4. Content View filters/versions content
         ↓
5. Publish Content View version
         ↓
6. Promote to Development
         ↓
7. Testing & validation
         ↓
8. Promote to QA
         ↓
9. More testing
         ↓
10. Promote to Staging
         ↓
11. Final validation
         ↓
12. Promote to Production
         ↓
13. Hosts consume content via activation keys
```

### Host Registration Flow

```
1. New RHEL host boots
         ↓
2. Runs registration script with activation key
         ↓
3. Foreman creates host record
         ↓
4. Katello attaches subscriptions
         ↓
5. Host configured with:
   - Repositories
   - Content view
   - Lifecycle environment
         ↓
6. Host can install/update packages
         ↓
7. Host reports facts to Foreman
         ↓
8. Foreman tracks compliance & updates
```

### CI/CD Deployment Flow

```
1. Developer commits code to feature branch
         ↓
2. GitHub Actions triggers on push
         ↓
3. Validation stage (syntax, lint, security scan)
         ↓
4. Unit tests (Terraform validate, Ansible syntax check)
         ↓
5. If PR to main: Request peer review
         ↓
6. After approval & merge to main:
         ↓
7. Deploy to Development environment
         ↓
8. Run integration tests
         ↓
9. If tests pass: Deploy to Staging
         ↓
10. Run full test suite
         ↓
11. Manual approval required for Production
         ↓
12. Deploy to Production
         ↓
13. Post-deployment validation
         ↓
14. Notify team of success/failure
```

---

## Security Architecture

### Network Security

```
Internet
    │
    ▼
┌─────────────────┐
│   Azure NSG     │ ← Only HTTPS from allowed IPs
│   (Firewall)    │   SSH from admin IPs only
└────────┬────────┘
         │
         ▼
┌─────────────────────┐
│  Public IP Address  │
└────────┬────────────┘
         │
         ▼
┌──────────────────────────────┐
│      Foreman/Katello VM      │
│  ┌────────────────────────┐  │
│  │  Firewalld             │  │ ← Additional host firewall
│  └────────────────────────┘  │
│  ┌────────────────────────┐  │
│  │  SELinux (Enforcing)   │  │ ← Mandatory access control
│  └────────────────────────┘  │
└──────────────────────────────┘
```

### Authentication & Authorization

1. **Multi-Factor Authentication**: Azure AD integration
2. **RBAC**: Role-based access control in Foreman
3. **SSH Keys**: No password authentication
4. **API Tokens**: Time-limited, scoped access
5. **Service Principals**: Azure resource access

### Secrets Management

```
Developer Workstation
         │
         ▼
    (Never in Git!)
         │
         ▼
  Environment Variables
         │
         ▼
   Azure Key Vault ←──┐
         │            │
         ▼            │
   Terraform/Ansible  │
         │            │
         ▼            │
   Foreman/Katello ───┘
   (Retrieves secrets at runtime)
```

### Encryption

- **In Transit**: TLS 1.2+ for all connections
- **At Rest**: Azure Disk Encryption for VM disks
- **Secrets**: Azure Key Vault with HSM backing
- **Backups**: Encrypted Azure Backup storage

---

## High Availability Design

For production environments, implement HA:

```
┌────────────────────────────────────────────────────┐
│             Azure Load Balancer                    │
└────────┬────────────────────┬──────────────────────┘
         │                    │
         ▼                    ▼
┌─────────────────┐  ┌─────────────────┐
│  Foreman Node 1 │  │  Foreman Node 2 │
│  (Active)       │  │  (Standby)      │
└────────┬────────┘  └────────┬─────────┘
         │                    │
         └──────────┬─────────┘
                    ▼
         ┌─────────────────────────┐
         │  Azure Database for     │
         │  PostgreSQL             │
         │  (Managed HA)           │
         └─────────────────────────┘
                    │
                    ▼
         ┌─────────────────────────┐
         │  Azure Files / Blob     │
         │  (Shared Pulp storage)  │
         └─────────────────────────┘
```

**Benefits**:
- No single point of failure
- Automatic failover
- Zero-downtime upgrades
- Better performance

---

## Disaster Recovery

### Backup Strategy

1. **VM Backups**: Azure Backup (daily, 30-day retention)
2. **Database Backups**: PostgreSQL dumps (every 6 hours)
3. **Configuration Backups**: Git repository (all IaC)
4. **Content Backups**: Pulp content export (weekly)

### Recovery Procedures

**Scenario 1: VM Failure**
```
1. Deploy new VM from Terraform
2. Restore latest Azure Backup
3. Verify services
Duration: 30-60 minutes
```

**Scenario 2: Complete Region Failure**
```
1. Deploy infrastructure in secondary region (Terraform)
2. Restore database from backup
3. Restore Pulp content
4. Update DNS
5. Verify functionality
Duration: 2-4 hours
```

**Scenario 3: Configuration Error**
```
1. Identify bad commit in Git
2. git revert <commit>
3. CI/CD deploys previous config
Duration: 5-15 minutes
```

---

## Scalability Considerations

### Vertical Scaling (Scale Up)

Increase VM size as workload grows:
- Dev: Standard_D4s_v3 (4 cores, 16GB RAM)
- Staging: Standard_D8s_v3 (8 cores, 32GB RAM)
- Production: Standard_D16s_v3 (16 cores, 64GB RAM)

### Horizontal Scaling (Scale Out)

Add smart proxies for distributed workloads:
```
         Foreman Central
                │
        ┌───────┴───────┐
        │               │
    Smart Proxy     Smart Proxy
    (US East)       (US West)
        │               │
    Hosts (1-1000)  Hosts (1-1000)
```

### Content Delivery Optimization

- **Smart Proxies**: Distribute content closer to hosts
- **On-Demand Sync**: Download packages only when needed
- **CDN Integration**: Leverage Azure CDN for content delivery
- **Content Deduplication**: Pulp deduplicates identical content

---

## Best Practices Implemented

1. ✅ **Immutable Infrastructure**: Content views are versioned
2. ✅ **Configuration as Code**: All config in Git
3. ✅ **Automated Testing**: CI/CD validates all changes
4. ✅ **Security by Default**: Firewall rules, encryption, RBAC
5. ✅ **Monitoring & Logging**: Azure Monitor integration
6. ✅ **Documentation as Code**: Docs versioned with code
7. ✅ **Disaster Recovery**: Multiple backup strategies
8. ✅ **Cost Optimization**: Right-sized resources, auto-shutdown

---

## Conclusion

This architecture provides:
- **Reliability**: Multiple layers of redundancy
- **Security**: Defense in depth approach
- **Scalability**: Horizontal and vertical scaling options
- **Maintainability**: GitOps with automated deployments
- **Observability**: Comprehensive logging and monitoring
- **Cost-Effectiveness**: Optimized resource usage

The design follows industry best practices and provides a solid foundation for managing enterprise RHEL infrastructure at scale.

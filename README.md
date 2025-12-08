# Foreman/Katello Ansible Automation Project

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Ansible](https://img.shields.io/badge/Ansible-2.15+-blue.svg)](https://www.ansible.com/)
[![Terraform](https://img.shields.io/badge/Terraform-1.5+-purple.svg)](https://www.terraform.io/)

A comprehensive, production-ready Ansible automation framework for Foreman/Katello lifecycle management, designed with GitOps principles and infrastructure-as-code best practices.

## 🎯 Project Overview

This project demonstrates enterprise-grade automation for **Red Hat Foreman/Katello**, covering:

- **Content Management**: Lifecycle environments, content views, activation keys
- **Host Provisioning**: Bare metal, virtual machines, cloud instances
- **Configuration Management**: Host groups, parameters, Puppet/Ansible integration
- **Subscription Management**: Red Hat subscriptions, repositories, products
- **Compliance & Reporting**: OpenSCAP policies, compliance reports

### What is Foreman/Katello?

**Foreman** is an open-source lifecycle management tool for physical and virtual servers that provides:
- Provisioning and deployment
- Configuration management (Puppet, Ansible, Salt)
- Patch management
- Bare metal, VM, and cloud provisioning

**Katello** is a plugin for Foreman that adds:
- Content management (RPMs, Docker containers, Puppet modules)
- Subscription management for Red Hat products
- Lifecycle environment management (Dev → QA → Prod)
- Content views for controlled content promotion

Together, they form **Red Hat Satellite** (the commercial version).

## 📚 Learning Objectives

By working through this project, you will master:

1. **Foreman/Katello API**: All major API endpoints and operations
2. **Ansible Best Practices**: Roles, collections, idempotency, error handling
3. **GitOps Workflows**: Config-as-code, version control, automated deployments
4. **Infrastructure as Code**: Terraform for infrastructure, Ansible for configuration
5. **CI/CD Integration**: Automated testing and deployment pipelines
6. **Enterprise Patterns**: High availability, disaster recovery, security

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     GitOps Repository                        │
│  (Infrastructure & Configuration as Code)                    │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│                    CI/CD Pipeline                            │
│  • Validate Terraform/Ansible syntax                        │
│  • Run tests (molecule, terraform validate)                 │
│  • Apply infrastructure changes                             │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│                  Terraform Layer                             │
│  • Provision Foreman/Katello server (VM/Cloud)              │
│  • Network configuration                                     │
│  • Storage setup                                             │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│                   Ansible Layer                              │
│  ┌──────────────────────────────────────────────────────┐   │
│  │  Foreman/Katello Configuration Roles                 │   │
│  ├──────────────────────────────────────────────────────┤   │
│  │  • Organizations & Locations                         │   │
│  │  • Lifecycle Environments (Dev/QA/Prod)              │   │
│  │  • Content Views & Composite Content Views           │   │
│  │  • Activation Keys                                   │   │
│  │  • Host Groups & Compute Profiles                    │   │
│  │  • Provisioning Templates                            │   │
│  │  • Users, Roles & Permissions                        │   │
│  └──────────────────────────────────────────────────────┘   │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│              Foreman/Katello Server                          │
│  ┌────────────────┐  ┌────────────────┐                     │
│  │   PostgreSQL   │  │     Pulp       │                     │
│  │   Database     │  │  (Content Mgmt)│                     │
│  └────────────────┘  └────────────────┘                     │
│  ┌────────────────┐  ┌────────────────┐                     │
│  │    Foreman     │  │    Katello     │                     │
│  │     Core       │  │     Plugin     │                     │
│  └────────────────┘  └────────────────┘                     │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│                  Managed Hosts                               │
│  • RHEL 7/8/9 servers                                        │
│  • CentOS/Rocky/Alma Linux                                   │
│  • Debian/Ubuntu (limited support)                           │
└─────────────────────────────────────────────────────────────┘
```

## 🚀 Quick Start

### Prerequisites

- **Ansible** 2.15 or higher
- **Terraform** 1.5 or higher
- **Python** 3.8+
- **Git**
- Access to a Foreman/Katello server (or resources to deploy one)

### Installation

1. **Clone the repository**:
```bash
git clone https://github.com/yourusername/foreman-katello-automation.git
cd foreman-katello-automation
```

2. **Install Ansible dependencies**:
```bash
ansible-galaxy collection install -r ansible/requirements.yml
pip install -r requirements.txt
```

3. **Configure environment variables**:
```bash
cp .env.example .env
# Edit .env with your Foreman/Katello credentials
```

4. **Deploy Foreman/Katello infrastructure** (optional):
```bash
cd terraform/environments/dev
terraform init
terraform plan
terraform apply
```

5. **Run Ansible playbooks**:
```bash
cd ansible
ansible-playbook -i inventory/dev.yml playbooks/configure_foreman.yml
```

## 📖 Documentation

Comprehensive documentation is available in the `docs/` directory:

- **[Getting Started Guide](docs/tutorials/01-getting-started.md)**: First steps with the project
- **[Foreman/Katello Concepts](docs/tutorials/02-foreman-concepts.md)**: Core concepts explained
- **[API Reference](docs/api-reference/README.md)**: Complete API documentation
- **[Architecture Deep Dive](docs/architecture/README.md)**: System design patterns
- **[DevOps Patterns](docs/architecture/devops-patterns.md)**: Industry best practices
- **[Interview Preparation](docs/tutorials/interview-prep.md)**: Common questions and answers

## 🛠️ Project Structure

```
.
├── ansible/                    # Ansible automation
│   ├── roles/                  # Reusable Ansible roles
│   │   ├── foreman_organization/
│   │   ├── foreman_lifecycle/
│   │   ├── foreman_content_view/
│   │   ├── foreman_activation_key/
│   │   ├── foreman_host_group/
│   │   └── foreman_user_management/
│   ├── playbooks/              # Orchestration playbooks
│   ├── inventory/              # Environment-specific inventories
│   ├── group_vars/             # Group variables
│   └── library/                # Custom Ansible modules
├── terraform/                  # Infrastructure as Code
│   ├── modules/                # Reusable Terraform modules
│   │   ├── foreman/           # Foreman server deployment
│   │   ├── network/           # Network configuration
│   │   └── storage/           # Storage setup
│   └── environments/           # Environment-specific configs
│       ├── dev/
│       ├── staging/
│       └── prod/
├── tests/                      # Testing suite
│   ├── api/                    # API integration tests
│   ├── integration/            # Integration tests
│   └── unit/                   # Unit tests
├── scripts/                    # Helper scripts
├── ci-cd/                      # CI/CD pipeline definitions
│   ├── github-actions/
│   ├── gitlab-ci/
│   └── jenkins/
└── docs/                       # Documentation
    ├── tutorials/
    ├── architecture/
    └── api-reference/
```

## 🔑 Key Features

### 1. **Modular Ansible Roles**
Each role is self-contained and reusable:
```yaml
# Example: Create organization
- include_role:
    name: foreman_organization
  vars:
    org_name: "Production"
    org_description: "Production environment organization"
```

### 2. **Data-Driven Configuration**
All configuration is defined in YAML:
```yaml
# group_vars/all.yml
foreman_organizations:
  - name: "Development"
    lifecycle_environments:
      - name: "Dev"
      - name: "QA"
      - name: "Prod"
```

### 3. **GitOps Workflow**
- All changes tracked in Git
- Pull request reviews before deployment
- Automated validation and testing
- Immutable infrastructure principles

### 4. **Comprehensive Testing**
- Unit tests for Ansible modules
- Integration tests for API operations
- Molecule for role testing
- Terraform validation

### 5. **CI/CD Integration**
Pre-configured pipelines for:
- GitHub Actions
- GitLab CI
- Jenkins

## 🎓 Learning Path

### Beginner (Week 1-2)
1. Read [Foreman/Katello Concepts](docs/tutorials/02-foreman-concepts.md)
2. Follow [Getting Started Guide](docs/tutorials/01-getting-started.md)
3. Deploy a test Foreman server
4. Run basic playbooks (organization, lifecycle environments)

### Intermediate (Week 3-4)
1. Study [API Reference](docs/api-reference/README.md)
2. Create custom content views
3. Set up host provisioning
4. Configure activation keys and host groups

### Advanced (Week 5-6)
1. Implement GitOps workflow
2. Set up CI/CD pipeline
3. Create custom Ansible modules
4. Design high-availability architecture

## 🏢 Enterprise Use Cases

### Use Case 1: Multi-Tenant SaaS Platform
**Scenario**: Manage 100+ RHEL servers for different customers

**Solution**:
- Separate organizations per customer
- Custom lifecycle environments
- Isolated content views
- Role-based access control (RBAC)

### Use Case 2: Compliance-Driven Financial Services
**Scenario**: Maintain SOC2/PCI-DSS compliance

**Solution**:
- OpenSCAP integration
- Automated compliance reporting
- Audit trails for all changes
- Immutable infrastructure

### Use Case 3: Hybrid Cloud Management
**Scenario**: Manage on-premise + AWS + Azure VMs

**Solution**:
- Multi-cloud compute resources
- Unified provisioning templates
- Centralized patch management
- Consistent configuration across clouds

## 🔄 DevOps Patterns Implemented

### 1. **GitOps**
- Infrastructure and configuration versioned in Git
- Declarative desired state
- Automated reconciliation

### 2. **Immutable Infrastructure**
- Servers provisioned from templates
- No manual configuration
- Replace instead of update

### 3. **Configuration as Code**
- All settings in version-controlled files
- Peer review before changes
- Automated deployment

### 4. **Continuous Delivery**
- Automated testing on every commit
- Progressive deployment (dev → staging → prod)
- Rollback capabilities

### 5. **Infrastructure as Code**
- Terraform for infrastructure provisioning
- Declarative resource definitions
- State management

## 🧪 API Coverage

This project demonstrates all major Foreman/Katello API endpoints:

| Category | API Endpoints | Implemented |
|----------|--------------|-------------|
| Organizations | `/api/organizations` | ✅ |
| Lifecycle Environments | `/api/lifecycle_environments` | ✅ |
| Content Views | `/api/content_views` | ✅ |
| Activation Keys | `/api/activation_keys` | ✅ |
| Host Groups | `/api/hostgroups` | ✅ |
| Hosts | `/api/hosts` | ✅ |
| Repositories | `/api/repositories` | ✅ |
| Subscriptions | `/api/subscriptions` | ✅ |
| Users | `/api/users` | ✅ |
| Roles | `/api/roles` | ✅ |
| Compute Resources | `/api/compute_resources` | ✅ |
| Provisioning Templates | `/api/provisioning_templates` | ✅ |

## 🤝 Contributing

Contributions are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) for details.

## 📝 License

This project is licensed under the MIT License - see [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Red Hat Foreman/Katello teams
- Ansible community
- theforeman.foreman Ansible collection maintainers

## 📞 Support & Resources

- **Official Foreman Docs**: https://theforeman.org/documentation.html
- **Katello Docs**: https://theforeman.org/plugins/katello/
- **Ansible Collections**: https://console.redhat.com/ansible/automation-hub/
- **API Documentation**: https://your-foreman-server/apidoc

## 🎯 Interview Preparation

This project covers key topics for DevOps/SRE interviews:

✅ Infrastructure as Code (Terraform)
✅ Configuration Management (Ansible)
✅ API Integration and Automation
✅ GitOps Workflows
✅ CI/CD Pipelines
✅ Linux System Administration
✅ Container Orchestration
✅ Security & Compliance
✅ High Availability Design
✅ Monitoring & Observability

See [docs/tutorials/interview-prep.md](docs/tutorials/interview-prep.md) for detailed interview questions and answers.

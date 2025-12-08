# Interview Preparation Guide - Foreman/Katello & DevOps

## Overview

This guide prepares you for technical interviews focused on Foreman/Katello, Ansible automation, infrastructure as code, and DevOps practices.

## Interview Question Categories

1. Foreman/Katello Core Concepts
2. Ansible Automation
3. Infrastructure as Code (Terraform)
4. GitOps & CI/CD
5. API Integration
6. Cloud Architecture (Azure)
7. DevOps Patterns & Best Practices
8. Troubleshooting Scenarios

---

## 1. Foreman/Katello Core Concepts

### Q1: What is Foreman/Katello and how does it differ from Red Hat Satellite?

**Answer:**

**Foreman** is an open-source lifecycle management tool for physical and virtual servers that provides:
- Provisioning (bare metal, VM, cloud)
- Configuration management (Puppet, Ansible, Salt)
- Patch management
- Reporting and monitoring

**Katello** is a Foreman plugin that adds:
- Content management (RPM, Container images, Puppet modules)
- Subscription management
- Lifecycle environment management
- Content Views for versioned content delivery

**Red Hat Satellite** is the commercial version that:
- Bundles Foreman + Katello
- Adds enterprise support from Red Hat
- Includes additional certifications and testing
- Provides integrated Red Hat subscription management

**Analogy**: Think of it like RHEL vs CentOS - same core technology, but Satellite adds enterprise features and support.

**In this project:** We use open-source Foreman/Katello to demonstrate the concepts, but the skills directly transfer to Red Hat Satellite.

---

### Q2: Explain the Lifecycle Environment concept and why it's important.

**Answer:**

**Lifecycle Environments** define the content promotion path through your infrastructure.

**Example Path:**
```
Library → Development → QA → Staging → Production
```

**Why Important:**

1. **Controlled Updates**: Content doesn't reach production without passing through testing stages
2. **Environment Parity**: Ensures dev, staging, and prod use consistent package versions
3. **Rollback Safety**: Can revert to previous content view version if issues arise
4. **Compliance**: Provides audit trail for change management
5. **Risk Mitigation**: Catches issues in lower environments before production impact

**Real-World Scenario:**
- Week 1: New kernel update lands in Library
- Week 2: Promote to Development, dev team tests applications
- Week 3: Promote to QA, formal testing begins
- Week 4: Promote to Staging, production-like testing
- Week 5: Promote to Production after all validations pass

**Business Value**: Prevents outages from untested updates, reduces downtime, maintains compliance.

---

### Q3: What is a Content View and how does it differ from a Repository?

**Answer:**

**Repository:**
- Raw collection of packages from upstream (Red Hat, EPEL, etc.)
- Example: "RHEL 9 BaseOS" repository contains 5,000+ packages
- Synced from external sources
- Not directly consumed by hosts

**Content View:**
- Filtered, versioned snapshot of one or more repositories
- Example: "Web Server Content View" might include:
  - Only Apache, PHP packages (not all 5,000)
  - Specific versions tested together
  - Multiple repositories combined
- Published as immutable versions (v1.0, v1.1, etc.)
- What hosts actually consume

**Analogy:**
- **Repository** = Warehouse with all inventory
- **Content View** = Curated product catalog for specific customers

**Example Use Case:**
```yaml
Content View: "Production-Web-Stack"
  Includes:
    - RHEL 9 BaseOS (filtered: only base packages)
    - RHEL 9 AppStream (filtered: httpd, php modules only)
    - EPEL 9 (filtered: specific utilities)
  Version: 5.2
  Published: 2024-11-15
  Promoted to: Production environment
```

**Benefits:**
- **Consistency**: All web servers get identical packages
- **Testing**: Version 5.2 tested in QA before production
- **Rollback**: Can revert to version 5.1 if issues
- **Compliance**: Know exactly what's deployed where

---

### Q4: Explain Activation Keys and their purpose.

**Answer:**

**Activation Keys** are reusable credentials for registering hosts to Foreman/Katello.

**Components:**
1. **Lifecycle Environment**: Which stage (Dev/QA/Prod)
2. **Content View**: Which package set
3. **Subscriptions**: Which Red Hat entitlements to auto-attach
4. **Repository Overrides**: Enable/disable specific repos
5. **Host Collections**: Auto-assign to groups

**Example:**
```yaml
Activation Key: "rhel9-web-prod"
  Environment: Production
  Content View: Production-Web-Stack
  Auto-attach: Yes
  Service Level: Premium
  Usage: Production
  Repositories:
    - RHEL 9 BaseOS: Enabled
    - RHEL 9 AppStream: Enabled
    - Optional Repos: Disabled
```

**Registration Command:**
```bash
subscription-manager register \
  --org="MyCompany" \
  --activationkey="rhel9-web-prod"
```

**Why Important:**

1. **No Manual Configuration**: One command registers and configures host
2. **Consistency**: All prod web servers get identical setup
3. **Security**: No username/password in scripts
4. **Automation**: Perfect for cloud-init, provisioning templates
5. **Multi-Tenancy**: Different keys for different teams/apps

**Real-World Pattern:**
```
rhel9-web-dev     → Dev environment, relaxed repos
rhel9-web-qa      → QA environment, stable versions
rhel9-web-prod    → Production, locked-down, tested versions
```

---

### Q5: How would you design a content promotion workflow for a financial services company with strict compliance requirements?

**Answer:**

**Requirements Analysis:**
- SOC 2, PCI-DSS compliance
- Change management approvals required
- 4-eyes principle (no single person can promote to prod)
- Full audit trail
- Rollback capability within 15 minutes
- Testing at each stage

**Proposed Architecture:**

```
┌──────────┐   ┌──────┐   ┌────────┐   ┌──────────┐   ┌──────────┐   ┌────────────┐
│ Library  │→→→│ Dev  │→→→│  QA    │→→→│ Staging  │→→→│ Pre-Prod │→→→│ Production │
└──────────┘   └──────┘   └────────┘   └──────────┘   └──────────┘   └────────────┘
     ↓            ↓            ↓             ↓              ↓                ↓
  Auto Sync   Dev Tests   Automated    Integration   Security      Manual Approval
              Pass?       Testing      Testing       Scanning      + Change Ticket
                          Pass?        Pass?         Pass?         Required
```

**Implementation Details:**

1. **Library → Dev (Automated)**
   - Sync every night at 2 AM
   - Create content view version
   - Auto-promote to Dev

2. **Dev → QA (Semi-Automated)**
   - Dev team runs smoke tests
   - If pass: Auto-promote to QA
   - Slack notification to QA team

3. **QA → Staging (Automated after Tests)**
   - Automated integration test suite runs
   - Security vulnerability scan with OpenSCAP
   - If all pass: Promote to Staging
   - If fail: Rollback and alert

4. **Staging → Pre-Prod (Approval Required)**
   - Change management ticket created automatically
   - Senior engineer reviews and approves
   - 24-hour soak test period
   - Comparison against production metrics

5. **Pre-Prod → Production (Manual with Approval)**
   - Requires 2 approvals (4-eyes principle)
   - Scheduled maintenance window only
   - Gradual rollout: 10% → 50% → 100%
   - Automated rollback if error rate increases

**Compliance Features:**

- **Audit Trail**: Every promotion logged with user, timestamp, approval ticket
- **Immutable Versioning**: Content view versions are immutable, no changes post-publication
- **Rollback**: Previous version promotion takes < 5 minutes
- **Testing Evidence**: Automated tests generate reports stored in compliance system
- **Separation of Duties**: Dev can't promote to Prod, only Ops with approval

**Ansible Implementation:**
```yaml
- name: Promote Content View to Production
  theforeman.foreman.content_view_version:
    content_view: "{{ cv_name }}"
    lifecycle_environments: ["Production"]
  vars:
    approval_required: true
    approval_ticket: "CHG-12345"
    approved_by:
      - "senior.engineer@company.com"
      - "ops.manager@company.com"
    rollback_plan: "Promote CV version {{ cv_version - 1 }}"
```

**Interview Follow-Up Questions You Might Get:**
- Q: "How do you handle emergency security patches?"
  - A: "Fast-track process: expedited approval, smaller test scope, but still 2 approvals and staged rollout to catch issues"

- Q: "What if rollback fails?"
  - A: "We maintain multiple previous versions, test rollback procedures quarterly, and have cold standby content view that's known-good"

---

## 2. Ansible Automation Questions

### Q6: Explain idempotency and why it matters in Ansible.

**Answer:**

**Idempotency**: Running the same operation multiple times produces the same result as running it once.

**Example:**

**Idempotent (Good):**
```yaml
- name: Ensure user exists
  ansible.builtin.user:
    name: webadmin
    state: present
```
- Run 1: Creates user (changed=true)
- Run 2: User exists, no action (changed=false)
- Run 3: User exists, no action (changed=false)

**Not Idempotent (Bad):**
```bash
useradd webadmin  # Fails on second run!
```

**Why It Matters:**

1. **Safe to Re-run**: Can run playbook repeatedly without breaking things
2. **Desired State**: Focus on "what should be" not "how to get there"
3. **Drift Detection**: If changed=true, something was misconfigured
4. **Automation-Friendly**: CI/CD can run playbooks on every commit
5. **Troubleshooting**: Easy to fix issues - just re-run the playbook

**In This Project:**

All our Foreman roles are idempotent:
```yaml
- name: Create organization
  theforeman.foreman.organization:
    name: "Production"
    state: present  # Idempotent: creates if missing, no-op if exists
```

**Interview Tip**: Show understanding that idempotency is about desired state configuration, not procedural scripting.

---

### Q7: How would you structure Ansible code for a large enterprise with multiple teams and environments?

**Answer:**

**Recommended Structure:**

```
ansible/
├── inventories/           # Separate inventory per environment
│   ├── dev/
│   │   ├── hosts.yml
│   │   └── group_vars/
│   ├── staging/
│   └── prod/
├── roles/                 # Reusable roles
│   ├── common/           # Used by all servers
│   ├── webserver/
│   ├── database/
│   └── monitoring/
├── playbooks/            # Orchestration playbooks
│   ├── site.yml         # Master playbook
│   ├── webservers.yml
│   └── databases.yml
├── group_vars/           # Variables shared across inventories
│   ├── all.yml
│   ├── webservers.yml
│   └── databases.yml
└── ansible.cfg           # Configuration
```

**Key Principles:**

1. **Separation of Concerns**
   - Roles: Reusable components (how to configure a web server)
   - Playbooks: Orchestration (deploy entire application stack)
   - Inventory: Environment-specific data (IP addresses, hostnames)

2. **Variable Precedence Strategy**
   ```
   group_vars/all.yml          ← Defaults for everything
   group_vars/webservers.yml   ← Defaults for web servers
   inventories/prod/group_vars ← Production overrides
   host_vars/                  ← Specific host overrides
   ```

3. **Role Design Pattern**
   ```
   roles/webserver/
   ├── tasks/main.yml       # What to do
   ├── handlers/main.yml    # Service restarts
   ├── templates/           # Config file templates
   ├── files/               # Static files
   ├── vars/main.yml        # Role-specific vars (don't override)
   ├── defaults/main.yml    # Configurable defaults (can override)
   ├── meta/main.yml        # Dependencies
   └── README.md            # Documentation
   ```

4. **Environment Parity**
   - Same roles used in dev, staging, prod
   - Only inventory and variables differ
   - Prevents "works in dev, fails in prod"

5. **Secret Management**
   - Use Ansible Vault for sensitive data
   - Store vaulted files in `group_vars/*/vault.yml`
   - Reference secrets from main vars: `db_password: "{{ vault_db_password }}"`

**Multi-Team Strategy:**

```
ansible/
├── team-a/              # Team A's playbooks
│   ├── inventories/
│   ├── playbooks/
│   └── roles/
├── team-b/              # Team B's playbooks
├── shared-roles/        # Roles shared across teams
└── policies/            # Organizational standards
    ├── security.yml
    └── compliance.yml
```

**Best Practices Demonstrated in This Project:**

1. **Modular Roles**: Each Foreman operation (org, lifecycle, etc.) is separate
2. **Reusable**: Roles work with any Foreman server
3. **Configurable**: All settings in variables, no hard-coded values
4. **Documented**: Each role has README with examples
5. **Tagged**: Can run subsets with `--tags`

---

### Q8: How do you test Ansible roles before deploying to production?

**Answer:**

**Multi-Layer Testing Strategy:**

**1. Syntax Check (Fastest)**
```bash
ansible-playbook --syntax-check playbook.yml
```
- Validates YAML syntax
- Checks for obvious errors
- < 1 second

**2. Linting (ansible-lint)**
```bash
ansible-lint roles/webserver/
```
- Checks best practices
- Identifies potential issues
- Enforces code style
- ~5 seconds

**3. Dry Run (Check Mode)**
```bash
ansible-playbook playbook.yml --check --diff
```
- Shows what would change without making changes
- Safe to run against production
- ~30 seconds

**4. Molecule Testing (Recommended)**
```yaml
# molecule/default/molecule.yml
driver:
  name: docker
platforms:
  - name: rhel9-test
    image: registry.access.redhat.com/ubi9/ubi
provisioner:
  name: ansible
verifier:
  name: ansible

# Test sequence:
# 1. Create test container
# 2. Apply role
# 3. Verify idempotency (run again, should change nothing)
# 4. Run tests
# 5. Destroy container
```

```bash
molecule test
```

**5. Integration Testing**
- Deploy to dev environment
- Run automated test suite
- Verify services are working

**6. Staging Validation**
- Deploy to staging (prod clone)
- Run for 24-48 hours
- Monitor for issues

**Our CI/CD Pipeline:**

```yaml
# .github/workflows/ansible-test.yml
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Syntax Check
        run: ansible-playbook --syntax-check playbooks/*.yml

      - name: Lint
        run: ansible-lint

      - name: Molecule Test
        run: |
          pip install molecule molecule-docker
          cd roles/foreman_organization
          molecule test

      - name: Deploy to Dev
        if: github.ref == 'refs/heads/main'
        run: ansible-playbook -i inventories/dev playbooks/site.yml

      - name: Run Integration Tests
        run: ansible-playbook tests/integration.yml
```

**Testing Best Practices:**

1. **Test Early**: Syntax check on every commit
2. **Test Often**: Lint and molecule tests in CI/CD
3. **Test Realistically**: Integration tests in dev environment
4. **Test Continuously**: Staging environment always mirrors prod
5. **Test Rollback**: Verify rollback procedures work

**Real-World Example:**

```yaml
# tests/integration/test_foreman_config.yml
- name: Verify Foreman Configuration
  hosts: foreman_servers
  tasks:
    - name: Check organizations exist
      uri:
        url: "{{ foreman_url }}/api/organizations"
        user: "{{ foreman_user }}"
        password: "{{ foreman_pass }}"
      register: orgs
      failed_when: orgs.json.total < 1

    - name: Verify lifecycle environments
      uri:
        url: "{{ foreman_url }}/katello/api/environments"
      register: envs
      failed_when: "'Production' not in (envs.json.results | map(attribute='name'))"
```

---

## 3. Infrastructure as Code (Terraform)

### Q9: Explain Terraform state and why it's critical.

**Answer:**

**Terraform State** is a JSON file that tracks the current state of your infrastructure.

**What's in State:**
- Resource IDs (VM ID, Network ID, etc.)
- Resource attributes (IP addresses, sizes, etc.)
- Dependencies between resources
- Metadata (provider versions, Terraform version)

**Example State:**
```json
{
  "resources": [
    {
      "type": "azurerm_virtual_machine",
      "name": "foreman",
      "instances": [{
        "attributes": {
          "id": "/subscriptions/.../resourceGroups/.../providers/Microsoft.Compute/virtualMachines/foreman-vm",
          "location": "eastus",
          "vm_size": "Standard_D4s_v3",
          "ip_address": "20.120.45.123"
        }
      }]
    }
  ]
}
```

**Why Critical:**

1. **Mapping**: Links Terraform config to real resources
   - Without state: Terraform doesn't know what it created
   - With state: Terraform knows which VM is "foreman-vm"

2. **Performance**: Caches resource attributes
   - Without state: Must query Azure API for every resource on every run
   - With state: Only queries what's needed

3. **Collaboration**: Shared truth for teams
   - Without state: Team members overwrite each other's changes
   - With state: Locking prevents concurrent modifications

4. **Planning**: Enables terraform plan
   - Compares desired config vs current state
   - Shows what will change

**State Management Best Practices:**

**Bad (Default):**
```hcl
# State stored locally in terraform.tfstate
# Problems:
# - Lost if laptop dies
# - Can't collaborate
# - No locking
# - Secrets visible in plain text
```

**Good (Remote Backend):**
```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "terraform-state-rg"
    storage_account_name = "tfstate"
    container_name       = "tfstate"
    key                  = "foreman-prod.tfstate"

    # Benefits:
    # - Centralized storage
    # - Automatic locking
    # - Encryption at rest
    # - Team collaboration
    # - Version history
  }
}
```

**State Locking:**
```
Developer A: terraform apply
  → Acquires lock on state file
Developer B: terraform apply
  → Waits for lock...
  → Or fails with "state locked" error
Developer A: terraform apply completes
  → Releases lock
Developer B: terraform apply proceeds
```

**State Security:**

State files contain sensitive data:
- Resource IDs
- IP addresses
- Sometimes passwords (if not using secrets management)

**Protection:**
- ✅ Store in encrypted backend (Azure Storage with encryption)
- ✅ Enable access controls (RBAC)
- ✅ Use state locking
- ✅ Never commit state to Git (add to .gitignore)
- ✅ Use remote state data sources to share data between teams

**In This Project:**

```hcl
# terraform/environments/prod/main.tf
terraform {
  backend "azurerm" {
    resource_group_name  = "terraform-state-rg"
    storage_account_name = "tfstateforeman"
    container_name       = "tfstate"
    key                  = "prod/foreman.tfstate"
  }
}
```

**Interview Follow-Up:**
- Q: "What if state gets corrupted?"
  - A: "Azure Storage keeps version history, can restore previous version. Also can use `terraform import` to rebuild state from existing resources."

- Q: "How do you share state between teams?"
  - A: "Use remote state data sources. Team A outputs values, Team B reads them via data source, no direct state sharing needed."

---

## 4. GitOps & CI/CD

### Q10: Explain GitOps and how it differs from traditional deployment.

**Answer:**

**GitOps Principles:**

1. **Declarative**: Infrastructure defined in Git
2. **Versioned**: All changes tracked with Git history
3. **Immutable**: No manual changes, only Git commits
4. **Automatically Applied**: CI/CD syncs Git to reality

**Traditional Deployment:**
```
Developer → SSH to server → Manually run commands → Hope you remember what you did
```

**Problems:**
- No history of changes
- No way to replicate in other environments
- Configuration drift over time
- No peer review
- Can't rollback easily

**GitOps Workflow:**
```
1. Developer creates pull request with infrastructure change
2. Automated tests run (terraform plan, ansible lint)
3. Peer review and approval
4. Merge to main branch
5. CI/CD automatically applies changes
6. Changes deployed to environments
```

**Example:**

**Traditional:**
```bash
# Manually on Foreman server
hammer organization create --name "NewOrg"
hammer lifecycle-environment create --name "Dev" --prior "Library"
# ... 50 more commands ...
# Oops, made a mistake, how do I undo?
```

**GitOps:**
```yaml
# group_vars/all.yml
foreman_organizations:
  - name: "NewOrg"
    state: present

foreman_lifecycle_environments:
  - name: "Dev"
    prior: "Library"
```

**Commit, push, auto-deploy!**

**Benefits:**

1. **Audit Trail**: Git log shows who changed what and when
2. **Rollback**: `git revert` to undo changes
3. **Peer Review**: Pull requests enforce quality
4. **Consistency**: Same process for all environments
5. **Disaster Recovery**: Rebuild from Git repository
6. **Testing**: Changes tested before production
7. **Documentation**: Git is living documentation

**Our GitOps Implementation:**

```yaml
# .github/workflows/deploy.yml
on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Validate Terraform
        run: terraform validate

      - name: Lint Ansible
        run: ansible-lint

      - name: Deploy to Dev
        if: github.ref == 'refs/heads/main'
        run: |
          terraform apply -auto-approve
          ansible-playbook playbooks/configure_foreman.yml

      - name: Run Tests
        run: ansible-playbook tests/api/test_foreman_api.yml

      - name: Promote to Staging
        if: tests pass
        run: ansible-playbook playbooks/promote-to-staging.yml
```

**Real-World Scenario:**

**Problem**: Need to add new lifecycle environment "Pre-Production"

**Traditional Approach** (30 minutes, error-prone):
1. SSH to Foreman
2. Run hammer command
3. Repeat for staging environment
4. Repeat for production environment
5. Update documentation (maybe?)

**GitOps Approach** (5 minutes, reliable):
1. Edit `group_vars/all.yml`
   ```yaml
   foreman_lifecycle_environments:
     - name: "Pre-Production"
       prior: "Staging"
   ```
2. Commit and push
3. CI/CD automatically:
   - Validates syntax
   - Runs tests
   - Applies to dev
   - Applies to staging
   - Waits for approval
   - Applies to production
4. Documentation auto-generated from code

**Interview Key Point**: GitOps makes infrastructure changes as rigorous and reliable as software development. It's not just about automation, it's about process and quality.

---

### Q11: Design a CI/CD pipeline for this Foreman/Katello project.

**Answer:**

**Requirements:**
- Automated testing on every commit
- Manual approval for production
- Rollback capability
- Security scanning
- Cost optimization (don't run expensive tests unnecessarily)

**Pipeline Design:**

```
┌─────────────┐
│   Commit    │
│   to Git    │
└──────┬──────┘
       │
       ▼
┌─────────────────────────────────────┐
│   Stage 1: Fast Validation (1 min)  │
│   • Syntax check (Terraform, YAML)  │
│   • Linting (ansible-lint, tflint)  │
│   • Security scan (tfsec, trivy)    │
│   • Code formatting check            │
└──────────────┬──────────────────────┘
               │
         ┌─────▼─────┐
         │  Pass?    │
         └─────┬─────┘
               │ Yes
               ▼
┌─────────────────────────────────────┐
│   Stage 2: Unit Tests (5 min)       │
│   • Terraform validate               │
│   • Ansible syntax check             │
│   • Molecule tests for roles         │
│   • Mock API tests                   │
└──────────────┬──────────────────────┘
               │
         ┌─────▼─────┐
         │  Pass?    │
         └─────┬─────┘
               │ Yes
               ▼
┌─────────────────────────────────────┐
│   Stage 3: Dev Deploy (10 min)      │
│   • Terraform plan (dev env)         │
│   • Manual approval OR auto if PR    │
│   • Terraform apply (dev)            │
│   • Ansible playbook (configure)     │
└──────────────┬──────────────────────┘
               │
         ┌─────▼─────┐
         │  Deploy   │
         │  Success? │
         └─────┬─────┘
               │ Yes
               ▼
┌─────────────────────────────────────┐
│   Stage 4: Integration Tests (15min)│
│   • API endpoint tests               │
│   • Configuration validation         │
│   • Performance baseline             │
│   • Smoke tests                      │
└──────────────┬──────────────────────┘
               │
         ┌─────▼─────┐
         │  Pass?    │
         └─────┬─────┘
               │ Yes
               ▼
┌─────────────────────────────────────┐
│   Stage 5: Staging Deploy            │
│   • Requires main branch              │
│   • Terraform plan (staging)          │
│   • Manual approval required          │
│   • Terraform apply                   │
│   • Ansible configure                 │
│   • Full test suite                   │
└──────────────┬──────────────────────┘
               │
         ┌─────▼─────┐
         │  Deploy   │
         │  Success? │
         └─────┬─────┘
               │ Yes
               ▼
┌─────────────────────────────────────┐
│   Stage 6: Production Deploy         │
│   • Requires 2 approvals              │
│   • Change ticket required            │
│   • Maintenance window check          │
│   • Backup current state              │
│   • Terraform plan (prod)             │
│   • Manual approval                   │
│   • Canary deployment (10%)           │
│   • Monitor for 30 minutes            │
│   • Full deployment (100%)            │
│   • Post-deploy validation            │
└──────────────┬──────────────────────┘
               │
         ┌─────▼─────┐
         │  Success? │
         └─────┬─────┘
               │ No
               ▼
┌─────────────────────────────────────┐
│   Rollback Procedure                 │
│   • Revert Git commit                │
│   • Restore Terraform state           │
│   • Apply previous configuration      │
│   • Alert on-call team                │
└─────────────────────────────────────┘
```

**Implementation:**

```yaml
# .github/workflows/main.yml
name: Foreman CI/CD

on:
  push:
    branches: [main, develop, 'feature/**']
  pull_request:
    branches: [main]

jobs:
  # Stage 1: Fast Validation
  validate:
    runs-on: ubuntu-latest
    timeout-minutes: 5
    steps:
      - uses: actions/checkout@v4

      - name: Terraform Format Check
        run: terraform fmt -check -recursive

      - name: YAML Lint
        run: yamllint .

      - name: Ansible Lint
        run: ansible-lint

      - name: Security Scan
        uses: aquasecurity/trivy-action@master
        with:
          scan-type: 'config'

  # Stage 2: Unit Tests
  test:
    needs: validate
    runs-on: ubuntu-latest
    strategy:
      matrix:
        environment: [dev, staging, prod]
    steps:
      - uses: actions/checkout@v4

      - name: Terraform Validate
        run: |
          cd terraform/environments/${{ matrix.environment }}
          terraform init -backend=false
          terraform validate

      - name: Ansible Syntax Check
        run: |
          cd ansible
          ansible-playbook --syntax-check playbooks/*.yml

      - name: Molecule Test
        run: |
          pip install molecule molecule-docker
          cd ansible/roles/foreman_organization
          molecule test

  # Stage 3: Dev Deploy
  deploy-dev:
    needs: test
    if: github.ref == 'refs/heads/develop' || github.ref == 'refs/heads/main'
    runs-on: ubuntu-latest
    environment: development
    steps:
      - uses: actions/checkout@v4

      - uses: azure/login@v1
        with:
          creds: ${{ secrets.AZURE_CREDENTIALS }}

      - name: Terraform Plan
        run: |
          cd terraform/environments/dev
          terraform init
          terraform plan -out=tfplan

      - name: Terraform Apply
        run: |
          cd terraform/environments/dev
          terraform apply -auto-approve tfplan

      - name: Configure with Ansible
        run: |
          cd ansible
          ansible-playbook -i inventory/dev.yml playbooks/configure_foreman.yml

  # Stage 4: Integration Tests
  integration-test:
    needs: deploy-dev
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Run API Tests
        run: |
          cd tests/api
          ansible-playbook test_foreman_api.yml
        env:
          FOREMAN_URL: ${{ secrets.FOREMAN_DEV_URL }}
          FOREMAN_USERNAME: ${{ secrets.FOREMAN_USERNAME }}
          FOREMAN_PASSWORD: ${{ secrets.FOREMAN_PASSWORD }}

      - name: Performance Tests
        run: |
          cd tests/performance
          ansible-playbook performance-test.yml

  # Stage 5: Staging Deploy
  deploy-staging:
    needs: integration-test
    if: github.ref == 'refs/heads/main'
    runs-on: ubuntu-latest
    environment:
      name: staging
      url: https://foreman-staging.example.com
    steps:
      - uses: actions/checkout@v4
      # Similar to dev deploy...

  # Stage 6: Production Deploy
  deploy-prod:
    needs: deploy-staging
    if: github.ref == 'refs/heads/main'
    runs-on: ubuntu-latest
    environment:
      name: production
      url: https://foreman.example.com
    steps:
      - uses: actions/checkout@v4

      - name: Require Change Ticket
        run: |
          if [[ -z "${{ github.event.head_commit.message }}" =~ "CHG-" ]]; then
            echo "Production deployment requires change ticket"
            exit 1
          fi

      - name: Create Backup
        run: terraform show -json > backup-$(date +%s).json

      - uses: azure/login@v1
        with:
          creds: ${{ secrets.AZURE_CREDENTIALS_PROD }}

      - name: Terraform Plan
        run: |
          cd terraform/environments/prod
          terraform init
          terraform plan -out=tfplan

      - name: Manual Approval Required
        uses: trstringer/manual-approval@v1
        with:
          approvers: senior-ops-team
          minimum-approvals: 2

      - name: Terraform Apply
        run: |
          cd terraform/environments/prod
          terraform apply -auto-approve tfplan

      - name: Configure with Ansible
        run: |
          cd ansible
          ansible-playbook -i inventory/prod.yml playbooks/configure_foreman.yml

      - name: Smoke Test
        run: |
          curl -k https://foreman.example.com/api/status
          # Exit 1 if unhealthy

      - name: Notify Success
        uses: 8398a7/action-slack@v3
        with:
          status: ${{ job.status }}
          text: 'Production deployment successful'
```

**Key Features:**

1. **Fast Feedback**: Syntax errors caught in < 1 minute
2. **Parallel Testing**: Test all environments simultaneously
3. **Progressive Deployment**: Dev → Staging → Prod
4. **Safety Gates**: Manual approvals, change tickets
5. **Monitoring**: Smoke tests after each deploy
6. **Rollback**: Automated or manual

**Cost Optimization:**

- Only deploy to dev on feature branches
- Only deploy to staging on main branch
- Only deploy to prod with manual approval
- Destroy dev environments overnight
- Use spot instances for testing

**Interview Talking Points:**

- "This pipeline balances speed with safety"
- "We catch most issues in fast, cheap stages"
- "Expensive tests (integration, staging) only run when necessary"
- "Production has maximum safety: approvals, tickets, monitoring"
- "Rollback is as simple as reverting a Git commit"

---

## 5. API Integration

### Q12: How would you troubleshoot a failing Foreman API call?

**Answer:**

**Systematic Troubleshooting Approach:**

**Step 1: Verify Basic Connectivity**

```bash
# Can we reach the server?
ping foreman.example.com

# Is the service responding?
curl -k https://foreman.example.com/api/status

# Expected: HTTP 200 with JSON response
# If timeout: Firewall/network issue
# If 401: Authentication issue
# If 502/503: Foreman service down
```

**Step 2: Check Authentication**

```bash
# Test with known-good credentials
curl -k -u admin:password https://foreman.example.com/api/status

# If still failing, check user exists
hammer user list
hammer user info --login admin

# Check password hasn't expired
# Check user isn't locked
```

**Step 3: Examine the Exact API Call**

```bash
# Enable verbose output
curl -k -v -u admin:password https://foreman.example.com/api/organizations

# Look for:
# - Actual HTTP method used (GET/POST/PUT/DELETE)
# - Response headers
# - Status code
# - Error message in response body
```

**Step 4: Check Foreman Logs**

```bash
# SSH to Foreman server
ssh foreman.example.com

# Check main log
sudo tail -f /var/log/foreman/production.log

# Look for stack traces, error messages
# Note the request ID to correlate with curl call

# Check Rails console
sudo foreman-rake console
> Organization.all  # Test database connectivity
```

**Step 5: Verify API Permissions**

```bash
# Check user's permissions
hammer user info --login apiuser

# Check role assignments
hammer role list
hammer role filters --name "YourRole"

# Common issue: User has role but missing specific permissions
```

**Step 6: Test with Hammer CLI**

```bash
# If Hammer works but API fails, it's likely an API issue
hammer --debug organization list

# Hammer uses the same API, but debug shows exact API calls
```

**Step 7: Check Ansible Module Behavior**

```yaml
# Enable Ansible debugging
- name: Create Organization
  theforeman.foreman.organization:
    server_url: "{{ foreman_url }}"
    username: "{{ foreman_user }}"
    password: "{{ foreman_pass }}"
    name: "Test Org"
  register: result

- name: Debug result
  debug:
    var: result
    verbosity: 3

# Also run with:
ansible-playbook playbook.yml -vvv
```

**Common Issues and Solutions:**

**Issue 1: Self-Signed Certificate**
```
Error: SSL certificate verification failed
Solution:
  curl -k  # Skip certificate verification
  OR
  validate_certs: false  # In Ansible
```

**Issue 2: Incorrect API Endpoint**
```
Error: 404 Not Found
Problem: Using /api/environments instead of /katello/api/environments
Solution: Check API documentation at /apidoc
```

**Issue 3: Missing Organization Context**
```
Error: Organization not found
Problem: Many API calls require organization in URL
Wrong:  /api/lifecycle_environments
Right:  /katello/api/organizations/1/environments
```

**Issue 4: JSON Payload Format**
```
Error: 422 Unprocessable Entity
Problem: Incorrect JSON structure

Wrong:
{
  "name": "NewOrg"
}

Right:
{
  "organization": {
    "name": "NewOrg",
    "label": "neworg"
  }
}
```

**Issue 5: Rate Limiting**
```
Error: 429 Too Many Requests
Solution: Add retry logic with exponential backoff
```

**Debugging Playbook:**

```yaml
# debug-api.yml
- name: Debug Foreman API
  hosts: localhost
  gather_facts: false
  vars:
    foreman_url: "https://foreman.example.com"
    foreman_user: "admin"
    foreman_pass: "password"

  tasks:
    - name: Test 1 - Basic Connectivity
      uri:
        url: "{{ foreman_url }}/api/status"
        method: GET
        validate_certs: false
        status_code: [200, 401]
      register: connectivity_test
      ignore_errors: true

    - debug:
        msg: "Connectivity: {{ 'OK' if connectivity_test.status == 200 else 'FAILED' }}"

    - name: Test 2 - Authentication
      uri:
        url: "{{ foreman_url }}/api/status"
        method: GET
        user: "{{ foreman_user }}"
        password: "{{ foreman_pass }}"
        force_basic_auth: true
        validate_certs: false
      register: auth_test
      ignore_errors: true

    - debug:
        msg: "Authentication: {{ 'OK' if auth_test.status == 200 else 'FAILED - Check credentials' }}"

    - name: Test 3 - List Organizations
      uri:
        url: "{{ foreman_url }}/api/organizations"
        method: GET
        user: "{{ foreman_user }}"
        password: "{{ foreman_pass }}"
        force_basic_auth: true
        validate_certs: false
      register: orgs_test
      ignore_errors: true

    - debug:
        msg: "Found {{ orgs_test.json.total }} organization(s)"
      when: orgs_test.status == 200

    - name: Test 4 - Create Test Org
      uri:
        url: "{{ foreman_url }}/api/organizations"
        method: POST
        user: "{{ foreman_user }}"
        password: "{{ foreman_pass }}"
        force_basic_auth: true
        validate_certs: false
        body_format: json
        body:
          organization:
            name: "API-Test-{{ ansible_date_time.epoch }}"
            label: "apitest{{ ansible_date_time.epoch }}"
        status_code: [201, 422]
      register: create_test
      ignore_errors: true

    - debug:
        msg: "Create operation: {{ 'SUCCESS' if create_test.status == 201 else 'FAILED - ' + create_test.msg }}"

    - name: Final Summary
      debug:
        msg: |
          ═══════════════════════════════════
          API Troubleshooting Summary
          ═══════════════════════════════════
          Connectivity:    {{ 'OK' if connectivity_test.status == 200 else 'FAILED' }}
          Authentication:  {{ 'OK' if auth_test.status == 200 else 'FAILED' }}
          Read Access:     {{ 'OK' if orgs_test.status == 200 else 'FAILED' }}
          Write Access:    {{ 'OK' if create_test.status == 201 else 'FAILED' }}

          {% if auth_test.status != 200 %}
          Next Steps:
          1. Verify Foreman is running: systemctl status foreman
          2. Check credentials are correct
          3. Verify user has API permissions
          4. Check firewall allows HTTPS (443)
          {% endif %}
```

**Interview Key Points:**
- Demonstrate systematic approach (not random guessing)
- Show knowledge of logging and debugging tools
- Explain common issues and solutions
- Mention importance of documentation (/apidoc)

---

## Summary

This interview guide covers the essential topics for Foreman/Katello and DevOps roles. Key takeaways:

### Technical Skills Demonstrated
✅ Foreman/Katello architecture and concepts
✅ Ansible automation and best practices
✅ Terraform and Infrastructure as Code
✅ GitOps workflows and CI/CD pipelines
✅ API integration and troubleshooting
✅ Cloud architecture (Azure)
✅ Security and compliance
✅ DevOps patterns and methodologies

### Soft Skills to Emphasize
- **Problem-solving**: Systematic troubleshooting approach
- **Communication**: Explain complex topics simply
- **Collaboration**: GitOps enables team workflows
- **Continuous Learning**: Staying current with technologies
- **Business Focus**: Connect technical decisions to business value

### Interview Tips

1. **Use the STAR Method** for behavioral questions:
   - **S**ituation: Context
   - **T**ask: What needed to be done
   - **A**ction: What you did
   - **R**esult: Outcome and metrics

2. **Draw Diagrams**: Visual explanations are powerful

3. **Ask Clarifying Questions**: Shows you think before acting

4. **Discuss Trade-offs**: "It depends on..." shows maturity

5. **Reference This Project**: Concrete examples from real work

### Next Steps for Interview Prep

1. **Practice**: Set up the environment and run through scenarios
2. **Deep Dive**: Pick 2-3 topics to become expert-level
3. **Mock Interviews**: Practice with peers or mentors
4. **Portfolio**: Add this project to GitHub/LinkedIn
5. **Metrics**: Quantify achievements (reduced deployment time by X%, automated Y processes, etc.)

Good luck with your interviews! 🚀

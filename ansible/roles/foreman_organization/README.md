# Foreman Organization Role

## Description

This Ansible role manages Foreman/Katello **Organizations** - the top-level multi-tenant isolation boundary. Organizations provide complete separation of content, hosts, and configurations.

## What is a Foreman Organization?

In Foreman/Katello, an **Organization** is:
- **The highest level of multi-tenancy** - complete isolation between different business units, customers, or environments
- **Content ownership boundary** - Each organization has its own:
  - Repositories and content
  - Lifecycle environments
  - Content views
  - Activation keys
  - Subscriptions

Think of organizations like separate companies in a managed service provider environment, or different business units in an enterprise.

## Role Variables

### Required Variables

```yaml
foreman_organizations:
  - name: "Production"
    description: "Production environment organization"
    label: "prod_org"  # Immutable, used in API calls
    state: present
```

### Optional Variables

```yaml
foreman_server_url: "https://foreman.example.com"
foreman_username: "admin"
foreman_password: "changeme"
foreman_validate_certs: false
```

## Dependencies

- `theforeman.foreman` Ansible collection

## Example Playbook

```yaml
---
- name: Configure Foreman Organizations
  hosts: foreman_servers
  roles:
    - role: foreman_organization
      vars:
        foreman_organizations:
          - name: "Development"
            description: "Development environment"
            label: "dev"
            state: present

          - name: "Production"
            description: "Production environment"
            label: "prod"
            state: present
```

## Real-World Use Cases

### Use Case 1: Managed Service Provider (MSP)

An MSP managing infrastructure for 10 different customers:

```yaml
foreman_organizations:
  - name: "Customer-A-Corp"
    description: "Customer A Corporation infrastructure"
    label: "customer_a"

  - name: "Customer-B-Inc"
    description: "Customer B Inc infrastructure"
    label: "customer_b"
```

**Benefits**:
- Complete isolation between customers
- Separate billing and reporting
- Different subscription manifests per customer

### Use Case 2: Enterprise Multi-Environment

Large enterprise with dev/staging/prod environments:

```yaml
foreman_organizations:
  - name: "Development"
    description: "Development and testing"
    label: "dev"

  - name: "Production"
    description: "Production workloads"
    label: "prod"
```

### Use Case 3: Geographic Separation

Global company with regional datacenters:

```yaml
foreman_organizations:
  - name: "US-Operations"
    description: "United States operations"
    label: "us_ops"

  - name: "EU-Operations"
    description: "European Union operations"
    label: "eu_ops"

  - name: "APAC-Operations"
    description: "Asia-Pacific operations"
    label: "apac_ops"
```

## API Endpoints Used

This role uses the following Foreman API endpoints:

- `GET /api/organizations` - List organizations
- `POST /api/organizations` - Create organization
- `PUT /api/organizations/:id` - Update organization
- `DELETE /api/organizations/:id` - Delete organization

## Testing

```bash
# Test the role
cd ansible
ansible-playbook playbooks/configure_organizations.yml --check --diff

# Apply changes
ansible-playbook playbooks/configure_organizations.yml

# Verify via API
curl -k -u admin:password https://foreman.example.com/api/organizations | jq

# Verify via Hammer CLI
hammer organization list
```

## Interview Questions & Answers

### Q: What is the difference between Organization and Location in Foreman?

**A**:
- **Organization**: Top-level multi-tenancy boundary. Complete isolation of content, subscriptions, and lifecycle.
- **Location**: Physical or logical grouping within an organization (datacenter, region, building). Locations can span organizations.

Organizations answer "Who owns this?" while Locations answer "Where is this?"

### Q: Can a host belong to multiple organizations?

**A**: No. A host can only belong to one organization at a time, ensuring clean tenancy isolation. However, a host can belong to multiple locations.

### Q: Why do organizations have labels?

**A**: Labels are immutable identifiers used in API calls and backend systems. Names can be changed, but labels cannot. This ensures API stability and prevents breaking changes.

### Q: How do organizations relate to Red Hat subscriptions?

**A**: Each organization requires its own Red Hat subscription manifest. Subscriptions cannot be shared between organizations. This provides complete billing separation.

## License

MIT

## Author

DevOps Learning Project - Foreman/Katello Automation

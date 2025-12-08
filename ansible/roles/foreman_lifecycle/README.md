# Foreman Lifecycle Environment Role

## Description

This role manages **Lifecycle Environments** in Foreman/Katello - the content promotion path that controls how software updates flow through your infrastructure.

## What is a Lifecycle Environment?

A **Lifecycle Environment** defines a stage in your content promotion workflow. Content moves through these environments in a defined path before reaching production.

**Common Pattern:**
```
Library → Development → QA → Staging → Production
```

**Real-World Example:**
1. **Library**: Raw content synced from Red Hat or upstream repos
2. **Development**: Developers test new packages
3. **QA**: Quality assurance validates changes
4. **Staging**: Pre-production testing with prod-like data
5. **Production**: Live systems serving customers

## Why Lifecycle Environments Matter

**Problem Without Lifecycles:**
- Developers test on different package versions than production
- No controlled promotion of updates
- Difficult to rollback bad updates
- Testing environments drift from production

**Solution With Lifecycles:**
- **Controlled Promotion**: Content moves through defined stages
- **Version Consistency**: Each environment has a specific content version
- **Easy Rollback**: Revert to previous content view version
- **Environment Parity**: Staging mirrors production exactly

## Real-World Patterns

### Pattern 1: Standard Dev → Prod Pipeline

```yaml
foreman_lifecycle_environments:
  - name: "Development"
    prior: "Library"
  - name: "QA"
    prior: "Development"
  - name: "Staging"
    prior: "QA"
  - name: "Production"
    prior: "Staging"
```

**When to use**: Standard enterprise development workflow

### Pattern 2: Canary Deployment

```yaml
foreman_lifecycle_environments:
  - name: "Development"
    prior: "Library"
  - name: "QA"
    prior: "Development"
  - name: "Production-Canary"
    prior: "QA"
    description: "Small subset of production (5%)"
  - name: "Production"
    prior: "Production-Canary"
```

**When to use**: High-risk production changes, gradual rollout

## DevOps Pattern: Progressive Delivery

This role implements the **Progressive Delivery** pattern:

```
┌─────────┐     ┌──────┐     ┌────────┐     ┌────────────┐
│ Library │ --> │  Dev │ --> │   QA   │ --> │ Production │
└─────────┘     └──────┘     └────────┘     └────────────┘
```

**Benefits:**
- **Risk Reduction**: Problems caught in earlier stages
- **Faster Rollback**: Revert to previous content view
- **Compliance**: Audit trail of all promotions
- **Automation**: CI/CD can auto-promote after successful tests

## Interview Questions & Answers

### Q: What is the difference between a Lifecycle Environment and a Content View?

**A**:
- **Lifecycle Environment**: The WHERE - which stage in the promotion path
- **Content View**: The WHAT - which specific versions of content

Think of it like shipping: Lifecycle is the destination (warehouse, store, customer), Content View is the product and version being shipped.

### Q: Can you skip lifecycle environments?

**A**: No. Content must flow sequentially through the defined path. You cannot promote directly from Dev to Production if QA is in between. This enforces proper testing and change control.

### Q: Why is Library special?

**A**: Library is the base environment that:
- Receives content from repository syncs
- Cannot be deleted
- Acts as the source for all other environments
- Represents "raw" upstream content

## License

MIT

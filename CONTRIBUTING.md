# Contributing to Foreman/Katello Automation Project

Thank you for your interest in contributing! This document provides guidelines for contributing to this project.

## Getting Started

1. **Fork the repository** on GitHub
2. **Clone your fork** locally
   ```bash
   git clone https://github.com/YOUR-USERNAME/foreman-katello-automation.git
   cd foreman-katello-automation
   ```
3. **Create a branch** for your changes
   ```bash
   git checkout -b feature/your-feature-name
   ```

## Development Setup

Follow the setup instructions in `scripts/setup-workstation.sh`:

```bash
chmod +x scripts/setup-workstation.sh
./scripts/setup-workstation.sh
```

## Making Changes

### Code Standards

#### Terraform Code

- Use consistent formatting: `terraform fmt -recursive`
- Validate before committing: `terraform validate`
- Run security scan: `tfsec .`
- Add comments for complex logic
- Use descriptive variable names

**Example**:
```hcl
# Good
variable "vm_size" {
  description = "Azure VM size for Foreman server"
  type        = string
  default     = "Standard_D4s_v3"
}

# Bad
variable "size" {
  type = string
}
```

#### Ansible Code

- Follow YAML best practices
- Use `ansible-lint` to check playbooks
- Make roles idempotent
- Use meaningful task names
- Add tags for selective execution

**Example**:
```yaml
# Good
- name: Ensure Apache is installed and running
  ansible.builtin.package:
    name: httpd
    state: present
  tags:
    - webserver
    - packages

# Bad
- package:
    name: httpd
```

### Testing Requirements

All contributions must include tests:

1. **Terraform**: `terraform validate` passes
2. **Ansible**: `ansible-playbook --syntax-check` passes
3. **Linting**: `ansible-lint` and `yamllint` pass
4. **Integration**: API tests pass

Run all tests:
```bash
# Terraform
cd terraform/environments/dev
terraform validate

# Ansible
cd ansible
ansible-lint playbooks/*.yml
yamllint .

# API tests
cd tests/api
ansible-playbook test_foreman_api.yml
```

### Commit Messages

Follow [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>(<scope>): <subject>

<body>

<footer>
```

**Types**:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (formatting)
- `refactor`: Code refactoring
- `test`: Adding tests
- `chore`: Maintenance tasks

**Examples**:
```
feat(terraform): add high availability support for Foreman

Implements HA configuration with load balancer and multiple nodes.
Includes Azure Database for PostgreSQL for shared database.

Closes #123

---

fix(ansible): correct lifecycle environment ordering

Lifecycle environments must be created in dependency order.
Updated role to sort by 'prior' field before creation.

Fixes #456
```

### Pull Request Process

1. **Update documentation** if needed
2. **Add tests** for new functionality
3. **Ensure CI passes** (all tests green)
4. **Request review** from maintainers
5. **Address feedback** promptly
6. **Squash commits** if requested

### Pull Request Template

When creating a PR, include:

```markdown
## Description
Brief description of changes

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Documentation update
- [ ] Refactoring

## Testing
- [ ] Terraform validate passes
- [ ] Ansible syntax check passes
- [ ] Linting passes
- [ ] Integration tests pass

## Checklist
- [ ] Code follows project style
- [ ] Documentation updated
- [ ] Tests added/updated
- [ ] Commit messages follow guidelines
- [ ] No secrets in code

## Related Issues
Closes #XXX
```

## Code Review Guidelines

### For Contributors

- Respond to feedback within 3 days
- Be open to suggestions
- Ask questions if unclear
- Update PR based on feedback

### For Reviewers

- Be respectful and constructive
- Explain the "why" behind suggestions
- Approve if no blocking issues
- Test changes locally when possible

## Documentation

### When to Update Documentation

- Adding new features
- Changing existing behavior
- Fixing bugs that affect usage
- Improving architecture

### Documentation Standards

- Use clear, simple language
- Include examples
- Add diagrams where helpful
- Keep README.md up to date

## Issue Reporting

### Bug Reports

Include:
1. **Description**: What went wrong?
2. **Steps to Reproduce**: How to trigger the bug
3. **Expected Behavior**: What should happen
4. **Actual Behavior**: What actually happened
5. **Environment**: OS, versions, configuration
6. **Logs**: Relevant log output

**Template**:
```markdown
**Bug Description**
Clear description of the bug

**Steps to Reproduce**
1. Run command X
2. Click button Y
3. See error

**Expected Behavior**
Should do X

**Actual Behavior**
Does Y instead

**Environment**
- OS: Ubuntu 22.04
- Terraform: 1.5.0
- Ansible: 2.15.0
- Foreman: 3.9

**Logs**
```
Error message here
```
```

### Feature Requests

Include:
1. **Use Case**: What problem does this solve?
2. **Proposed Solution**: How should it work?
3. **Alternatives**: Other approaches considered
4. **Additional Context**: Screenshots, examples

## Security

### Reporting Security Issues

**DO NOT** open public issues for security vulnerabilities.

Instead, email security concerns to: [security@example.com]

Include:
- Description of vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (if any)

### Security Best Practices

- Never commit secrets or credentials
- Use environment variables for sensitive data
- Enable encryption for data at rest and in transit
- Follow principle of least privilege
- Keep dependencies updated

## Code of Conduct

### Our Standards

- Be respectful and inclusive
- Welcome newcomers
- Provide constructive feedback
- Focus on what's best for the project
- Show empathy towards others

### Unacceptable Behavior

- Harassment or discrimination
- Trolling or insulting comments
- Personal or political attacks
- Publishing others' private information
- Other unprofessional conduct

### Enforcement

Violations may result in:
1. Warning
2. Temporary ban
3. Permanent ban

Report violations to: [conduct@example.com]

## License

By contributing, you agree that your contributions will be licensed under the MIT License.

## Questions?

- **Documentation**: Check `docs/` directory
- **Slack**: Join #foreman-automation channel
- **Email**: foreman-automation@example.com
- **Issues**: Open a GitHub issue

## Recognition

Contributors will be:
- Listed in CONTRIBUTORS.md
- Mentioned in release notes
- Thanked in community updates

Thank you for contributing! 🎉

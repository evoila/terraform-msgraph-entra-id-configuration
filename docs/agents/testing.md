# Testing

Tests use Terraform's native framework (`tests/*.tftest.hcl`) with `mock_provider "msgraph"`. No tenant or
network is involved.

- Assertions check the request `body` each resource builds, not API responses.
- Use one file per feature area, named after it (`authentication_methods_policy_fido2.tftest.hcl`,
  `domains.tftest.hcl`). Cross-cutting checks get their own file (`variable_validations.tftest.hcl`).
- Supply mock defaults for any attribute a resource reads from another, such as an organization `url`:

```hcl
mock_provider "msgraph" {
  mock_resource "msgraph_update_resource" {
    defaults = { url = "organization/11111111-2222-3333-4444-555555555555" }
  }
}

run "test_preferred_language" {
  command = apply
  assert {
    condition     = msgraph_update_resource.entra_organization_update.body.preferredLanguage == var.organization_configuration.language
    error_message = "..."
  }
}
```

- `tests/tests.tfvars` holds a fixed fake `tenant_id`. It is the only `.tfvars` file that `.gitignore` lets
  through. Every other `.tfvars` file may hold real tenant data and stays uncommitted.

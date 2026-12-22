# CLAUDE.md

A reusable Terraform module (not a root config) that configures a Microsoft Entra ID tenant to Microsoft's
best practices through the `microsoft/msgraph` provider.

## Commands

```sh
terraform test -var-file=tests/tests.tfvars            # all tests, mocked provider, no tenant needed
terraform test -var-file=tests/tests.tfvars -filter=tests/organization.tftest.hcl   # one test file
terraform-docs -c .terraform-docs.yml .                # regenerate README.md docs block
```

On Windows, `-filter` needs a backslash (`'-filter=tests\organization.tftest.hcl'`). With a forward slash no test
runs, and Terraform still reports success.

`terraform apply` from the repo root hits a **real** dev tenant through the gitignored `test.auto.tfvars`;
verify changes with `terraform test`.

## Docs

- **Resources, variables, outputs**: before adding or changing any msgraph resource or input, read
  [docs/agents/terraform-conventions.md](docs/agents/terraform-conventions.md).
- **Tests**: before writing or changing a `.tftest.hcl`, read [docs/agents/testing.md](docs/agents/testing.md).
- **README**: the `BEGIN_TF_DOCS` block is generated; before editing README.md or any description, read
  [docs/agents/readme-docs.md](docs/agents/readme-docs.md).
- **Issues**: GitHub Issues via `gh`, see [docs/agents/issue-tracker.md](docs/agents/issue-tracker.md); labels in
  [docs/agents/triage-labels.md](docs/agents/triage-labels.md).
- **Domain language**: use the terms defined in [docs/GLOSSARY.md](docs/GLOSSARY.md).
- **ADRs**: in `docs/adr/`; see [docs/agents/domain.md](docs/agents/domain.md) for how to use them and the glossary.

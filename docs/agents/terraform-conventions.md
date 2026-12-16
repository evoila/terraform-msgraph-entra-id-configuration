# Terraform and msgraph conventions

## Resource bodies

- `body` mirrors the Graph API's camelCase JSON schema exactly. Variables stay snake_case and are mapped
  explicitly. Link the Graph API docs page in a comment above each resource.
- Tenant-wide settings are `msgraph_update_resource` (PATCH) against a fixed Graph path, e.g.
  `policies/authenticationMethodsPolicy/authenticationMethodConfigurations/fido2`.
- Every msgraph resource and data source sets `response_export_values = { "all" = "@" }`. `domains.tf` and
  `access_reviews.tf` don't yet; add it when you touch them.

## Endpoints that need multiple calls

Some Graph endpoints reject fields that belong to a later call. Check the endpoint docs before putting fields in
one body. Example: the domain-create endpoint rejects password-policy fields, so `msgraph_resource.domains` and
`msgraph_update_resource.domain_password_policy` are separate resources, linked with an explicit `depends_on`.

## Eventual consistency

Graph is eventually consistent: something created in one `apply` may not be readable yet by a data source that
depends on it. Use `depends_on` wherever ordering matters.

## Variables

- Group related settings into one `object({ ... optional(...) ... })` variable instead of many flat ones.
- Validate input in Terraform `validation` blocks (regex for emails, ISO 3166 country codes, URL prefix/length)
  so bad input fails at plan time instead of at the Graph API.
- Variable and output descriptions are the source for README docs; see [readme-docs.md](readme-docs.md).

## Outputs

Expose `<resource>.output.all`. Wrap it in `try(..., null)` when the resource is conditional (`count`/`for_each`).

## License-gated features

`local.tenant_license_level` (`Free`/`P1`/`P2`, worked out from `subscribed_skus` service plan GUIDs in
`locals.tf`) is the gate for P1/P2-only features.

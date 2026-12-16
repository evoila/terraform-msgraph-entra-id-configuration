# README generation

terraform-docs generates the `<!-- BEGIN_TF_DOCS -->...<!-- END_TF_DOCS -->` block in README.md (and in each
`examples/*` README) from:

- `variable` and `output` descriptions in the `.tf` files
- `_header.md` and `_footer.md`

Make changes in those sources, then regenerate:

```sh
terraform-docs -c .terraform-docs.yml .
```

The pre-commit `terraform_docs` hook runs the same command on commit. Content outside the generated block, such
as the feature checklist, is edited by hand in README.md.

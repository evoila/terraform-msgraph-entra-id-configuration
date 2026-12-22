---
status: accepted
---

# Removing an invited user deletes their account

Removing an invited user from `var.users` deletes the account in Entra ID, as it already does for directly created
users. Before this decision the account stayed in the tenant, so invited users kept their access after being removed from
the configuration. Being listed in `var.users` means the module manages that account, even if the invitation matched an account
that was already in the tenant.

Microsoft Graph has no endpoint to read an invitation back, so the deletion is a separate `msgraph_resource_action` with
`when = "destroy"` (msgraph provider 0.6.0 or later), which targets the user ID returned by the invitation.

## Considered options

- **Leave the account in place** (previous behaviour): rejected, because leftover access of invited users is a security gap.
- **A per-user opt-out from deletion**: deferred. It can be added later without breaking existing configurations.

## Consequences

- **The invitation must stay frozen after it is sent. Do not remove its `ignore_changes = [body]`.** Without it, any
  change to the invitation body, including `display_name`, re-sends the invitation and makes the user ID unknown during
  planning. That replaces the delete action, which deletes the account and invites the user again under a new object
  ID, losing their group memberships and roles.
- The delete action ignores changes to its URL and is replaced only together with the invitation on a changed email
  address. This keeps `-replace` on the invitation, or a change to any of its other arguments, from deleting the
  account. Do not remove these lifecycle rules either. The action keeps the object ID it was created with, and so
  does the invitation's output: if the account is deleted outside Terraform and invited again, remove the delete action
  from state and apply with `-replace` on the invitation, so that both pick up the new account.
- Only a changed `invited_user_email_address` replaces the invitation: the old account is deleted and the new address is
  invited. Case and surrounding spaces are ignored. Changes to the message, redirect URL or `invited_user_type` have no effect once the invitation is sent.
- Entra ID keeps deleted users for 30 days, during which they can be restored.

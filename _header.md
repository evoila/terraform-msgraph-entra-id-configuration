# Terraform MS Graph Entra ID configuration Module

This Terraform module is designed to simplify Entra ID tenant configuration, including organization settings, policies, custom domains and more. It is intended to automate Microsoft's [Entra ID best practices configuration](https://learn.microsoft.com/en-us/entra/architecture/secure-best-practices).

## Features

### Implemented features

- Configure basic [organization settings](https://learn.microsoft.com/en-us/graph/api/resources/organization).
- Configure the [authorization policy](https://learn.microsoft.com/en-us/graph/api/resources/authorizationpolicy).
- Enable or disable [security defaults](https://learn.microsoft.com/en-us/entra/fundamentals/security-defaults).
- Configure [authentication methods policies](https://learn.microsoft.com/en-us/graph/api/resources/authenticationmethodspolicies-overview):
  - [Email](https://learn.microsoft.com/en-us/graph/api/resources/emailauthenticationmethodconfiguration)
  - [FIDO2](https://learn.microsoft.com/en-us/graph/api/resources/fido2authenticationmethodconfiguration)
  - [Microsoft Authenticator](https://learn.microsoft.com/en-us/graph/api/resources/microsoftauthenticatorauthenticationmethodconfiguration)
  - [QR code pin](https://learn.microsoft.com/en-us/graph/api/resources/qrcodepinauthenticationmethodconfiguration)
  - [SMS](https://learn.microsoft.com/en-us/graph/api/resources/smsauthenticationmethodconfiguration)
  - [Software OATH](https://learn.microsoft.com/en-us/graph/api/resources/softwareoathauthenticationmethodconfiguration)
- Configure [custom domains](https://learn.microsoft.com/en-us/graph/api/resources/domain).

### Partially implemented features

The following features are not yet fully implemented, e.g. not all MS graph properties exposed yet - see below for current limitations:

- Configure [users](https://learn.microsoft.com/en-us/graph/api/resources/user) (create/update, built-in Entra role assignment)
- Configure [groups](https://learn.microsoft.com/en-us/graph/api/resources/group) (security and Microsoft 365 groups, including dynamic membership) and their owners/members
- Configure [access reviews](https://learn.microsoft.com/en-us/graph/api/resources/accessreviewsv2-overview)

### Planned features

- Configure [authentication methods policies](https://learn.microsoft.com/en-us/graph/api/resources/authenticationmethodspolicies-overview):
  - [External MFA](https://learn.microsoft.com/en-us/graph/api/resources/externalauthenticationmethodconfiguration)
  - [Temporary Access Pass](https://learn.microsoft.com/en-us/graph/api/resources/temporaryaccesspassauthenticationmethodconfiguration) (TAP)
  - [Verifiable credentials](https://learn.microsoft.com/en-us/graph/api/resources/verifiablecredentialsauthenticationmethodconfiguration)
  - [Voice](https://learn.microsoft.com/en-us/graph/api/resources/voiceauthenticationmethodconfiguration)
  - [X509 certificate](https://learn.microsoft.com/en-us/graph/api/resources/voiceauthenticationmethodconfiguration)

## Limitations

This module is under development and currently considered a [minimum viable product](https://en.wikipedia.org/wiki/Minimum_viable_product) (MVP). Please create an issue in the [module GitHub repository](https://github.com/evoila/terraform-msgraph-entra-id-configuration/issues) if you have feature requests.

> **IMPORTANT** Microsoft Graph uses an _eventual consistency_ model. This means, changes are not immediately visible after a write. See [designing for eventual consistency for Microsoft Entra](https://devblogs.microsoft.com/identity/designing-for-eventual-consistency-for-microsoft-entra/) for more details.

##

## Upgrading to v0.5.0

- **`enable_security_defaults = false` now turns security defaults off.** Before v0.5.0 `false` sent nothing to
  Microsoft Graph, so security defaults could still be on in the tenant. If yours is set to `false`, the next apply
  turns them off and the tenant loses their baseline MFA protection. Set up
  [Conditional Access](https://learn.microsoft.com/en-us/entra/identity/conditional-access/overview) policies or
  another way to enforce MFA first, or set the variable to `true` to keep security defaults. With `false`, the module
  now also needs the
  [permissions to update the policy](https://learn.microsoft.com/en-us/graph/api/identitysecuritydefaultsenforcementpolicy-update#permissions).
  With `true`, the upgrade only moves the resource to a new state address.
- v0.5.0 requires version `>= 0.6.0, < 1.0.0` of the `microsoft/msgraph` provider. If your configuration or
  dependency lock file holds an older version, allow 0.6.0 in your own version constraint and run
  `terraform init -upgrade`.
- **Never run the first plan after upgrading with `-refresh=false`.** A normal plan fills in the attributes added by
  newer provider versions while refreshing. Without the refresh, Terraform replaces invitations, domain
  verifications and group owner/member collections, which sends the invitations again.
- Apply the upgrade once **before** you remove invited users or destroy groups. The new destroy behaviour only works
  once it is in the Terraform state.
- **Don't change any `invited_user_email_address` in the apply that upgrades to v0.5.0.** The change is silently
  ignored, in that apply and in all later ones: nobody is invited and the old account stays. Upgrade and apply first,
  then change the address. Do not change it back after such an apply, because that deletes the account.
- Two entries in `users` can no longer use the same invited email address, ignoring case and surrounding spaces.
  Remove the extra entry before the first apply of the upgrade, which leaves the account in place.
- Groups with owners can now be destroyed. The module no longer removes owners when it destroys a group's owners
  collection, because Microsoft Graph refuses to remove a group's last user owner. You can still replace owners,
  but emptying `owners` now leaves the existing owners in place. To remove them, do so outside Terraform.
- The initial password of a directly created user is now only set when the account is created. Changing
  `user_passwords` or `force_change_password_next_sign_in` for an existing user no longer has any effect.
  Rotate passwords, including those of break-glass accounts, outside Terraform.
- An invitation is now sent only once. Renaming an invited user or changing other properties updates the account
  without sending another invitation.
- Changes to the invitation message, redirect URL, `invited_user_type` and other `invitation` settings have no
  effect after sending. Only a changed `invited_user_email_address` replaces the invitation and invites the new
  address. A change of only its case or surrounding spaces does not.
- **Removing an invited user from `users` now deletes their account**, including an account that existed before the
  invitation. Before v0.5.0 the account stayed in the tenant. Changing `invited_user_email_address` also deletes the
  old account. The first apply after upgrading only adds resources for existing invited users, it does not invite or
  delete anyone. See the warning under [Configuring Users](#configuring-users).

## Configuring Groups

The module can create and manage [security groups and Microsoft 365 groups](https://learn.microsoft.com/en-us/graph/api/resources/group), including [dynamic membership groups](https://learn.microsoft.com/en-us/entra/identity/users/groups-dynamic-membership) via `membership_rule` (requires an Entra ID P1 or higher license). Group owners and members are referenced by their existing Entra ID object ID (GUID) - creating or managing the underlying users is out of scope for this module.

> **NOTE**
>
> - Group membership (`owners`/`members`) is fully reconciled on every `terraform apply`: object IDs removed from the list are removed from the group in Entra ID, and any added are added. Owners can be replaced, but emptying `owners` leaves the existing owners in place; emptying `members` removes all members. If members are also managed by another process (for example manually, or via a dynamic membership rule), do not list them here to avoid Terraform reverting out-of-band changes.
> - Since owners are attached after group creation rather than at creation time, there is a brief window where a newly created group has no owner ("anonymously owned" in Microsoft Graph terms). Configure at least one owner for any group that needs to be manageable afterwards.

Here is an example of a security group and a dynamic Microsoft 365 group:

```hcl
groups = {
  engineering = {
    display_name  = "Engineering"
    mail_nickname = "engineering"
    group_types   = [] # plain security group
    owners        = ["11111111-2222-3333-4444-555555555555"]
    members = [
      "66666666-7777-8888-9999-000000000000",
      "77777777-8888-9999-0000-111111111111",
    ]
  }
  all_sales = {
    display_name    = "All Sales (dynamic)"
    mail_nickname   = "all-sales"
    mail_enabled    = true
    group_types     = ["Unified", "DynamicMembership"]
    visibility      = "Private"
    membership_rule = "(user.department -eq \"Sales\")"
  }
}
```

The group's Entra ID object ID is exposed via the `group_ids` output and can be referenced from other resources configured by this module, for example to scope an [access review](#configuring-access-reviews) to the `engineering` group:

```hcl
access_reviews = {
  engineering_review = {
    # ...
    scope = {
      template = "users_assigned_to_group"
      template_vars = {
        group_id = module.entra.group_ids["engineering"]
      }
    }
  }
}
```

or to scope an authentication method policy (for example FIDO2) to a managed group:

```hcl
authentication_methods_policy_configuration = {
  fido2 = {
    included_groups = [module.entra.group_ids["engineering"]]
  }
}
```

## Configuring Users

The module can create and manage [users](https://learn.microsoft.com/en-us/graph/api/resources/user) and assign
them a curated set of built-in Entra ID directory roles, tenant-wide. Its **primary use-cases** are onboarding of initial tenant admin accounts and the creation of [emergency access (break-glass) accounts](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/security-emergency-access). Use the official [Hashicorp AzureAD Terraform provider](https://registry.terraform.io/providers/hashicorp/azuread/) if you require full user-management capabilities.

> **WARNING: Removing a user from `users` deletes their account in Entra ID.**
>
> - This applies to directly created and invited users, including an invited user whose account **already existed** in
>   the tenant before the module invited them. Listing someone in `users` hands their account to the module.
> - Changing `invited_user_email_address` deletes the old account and invites the new address. This also happens if the
>   address is not known until apply, so set it to a value that is known during planning.
> - Switching an entry between `user_principal_name` and `invitation` deletes the account and creates a new one.
> - Renaming a map key in `users` deletes and recreates the user, unless you move the state. Before you apply, rename
>   the key in `user_passwords` too, and move every resource of that key with `terraform state mv` (or `moved` blocks).
>   All addresses are inside this module, for example `module.<name>.msgraph_resource.users["<key>"]`:
>   - all users: `msgraph_update_resource.user_properties["<key>"]` and, for each assigned role,
>     `msgraph_resource.user_role_assignments["<key>:<role name>"]`
>   - directly created users: `msgraph_resource.users["<key>"]` and, without a `user_passwords` entry,
>     `random_password.user["<key>"]`
>   - invited users: `terraform_data.invited_email["<key>"]`, `msgraph_resource_action.user_invitations["<key>"]` and
>     `msgraph_resource_action.user_deletions["<key>"]`
> - Renaming the key of an invited user without moving the state can even lose the new entry's account: the new
>   invitation can run before the old account is deleted. It then returns that account, which is deleted afterwards.
>   Restore the deleted account if this happens.
> - Using `-replace` or `terraform taint` on `msgraph_resource_action.user_deletions` or `terraform_data.invited_email`
>   deletes the account.
> - If an invited user's account is deleted outside Terraform and invited again, the module still holds the old object
>   ID. Removing the entry would then leave the new account in place. To fix this, run
>   `terraform state rm 'module.<name>.msgraph_resource_action.user_deletions["<key>"]'` and then
>   `terraform apply -replace='module.<name>.msgraph_resource_action.user_invitations["<key>"]'`. This invites the
>   user again.
> - Deleted accounts can be [restored](https://learn.microsoft.com/en-us/entra/fundamentals/users-restore) for 30 days.

Each entry in `users` is created in one of two mutually exclusive ways:

- **Directly** (set `user_principal_name`) - the module creates the user with a password via Microsoft Graph's
  `/users` endpoint. Initial passwords are supplied via the separate, sensitive `user_passwords` variable rather
  than `users` itself, since sensitive values cannot be used in `for_each`. Any user without a matching entry in
  `user_passwords` gets a random password auto-generated instead. The module does not output the generated
  value; it is only stored in the Terraform state. If you need to know a user's initial password, supply it in
  `user_passwords`.
- **By invitation** (set `invitation`) - the module creates the user via Microsoft Graph's
  [invitation resource](https://learn.microsoft.com/en-us/graph/api/resources/invitation), which e-mails the
  invitee a redemption link instead of the module assigning a password. Requires `allow_invites_from != "none"`
  (see [Configuring the Authorization Policy](#configuring-the-authorization-policy)).

All other attributes - `display_name`, `mobile_phone`, `department`, `assigned_roles`, etc. - are managed
identically regardless of which creation mode is used, including on invited users once they've redeemed (or even
before, since Microsoft Graph creates the user object synchronously as part of the invitation).

> **NOTE**
>
> - Adding module-created users to module-managed groups is not directly supported by the `users` variable. Add
>   the object ID (from the `user_ids` output, which covers both creation modes) to the relevant entry's
>   `members`/`owners` list in [`groups`](#configuring-groups) on a subsequent `terraform apply` instead, the same
>   way as for any pre-existing user.
> - Role assignments are always tenant-wide scoped (`directoryScopeId = "/"`); administrative-unit-scoped role
>   assignments are not supported.
> - `invitation.invited_user_type` (`Guest` or `Member`) controls what kind of user Microsoft Graph creates; this
>   is separate from `guest_user_role`, which controls the _default_ role Entra ID grants any guest, however
>   created (see [Configuring the Authorization Policy](#configuring-the-authorization-policy)).
> - `invitation.customized_message_body` is ignored when a service principal sends the invitation. See
>   [I notice that the custom message doesn't get included with invitation messages at times](https://learn.microsoft.com/en-us/entra/external-id/troubleshoot#i-notice-that-the-custom-message-doesnt-get-included-with-invitation-messages-at-times)

```hcl
users = {
  jane = {
    user_principal_name = "jane.doe@contoso.com"
    display_name        = "Jane Doe"
    mail_nickname       = "jane.doe"
    department          = "Engineering"
    usage_location       = "DE"
    assigned_roles       = ["User Administrator"]
  }
  external_auditor = {
    display_name = "External Auditor"
    department    = "Finance"
    invitation = {
      invited_user_email_address = "auditor@example.com"
      customized_message_body     = "You've been invited to review Contoso's Q1 financials."
    }
  }
}

user_passwords = {
  jane = {
    password = "..." # supply via a secrets-managed .tfvars or pipeline variables. Never commit this!
  }
}
```

## Configuring the Authorization Policy

The [authorization policy](https://learn.microsoft.com/en-us/graph/api/resources/authorizationpolicy) controls
tenant-wide authorization settings such as external invitations, self-service password reset, the default guest
user role, and what regular users are allowed to do (create apps, tenants, security groups, or consent to
application permissions).

Here's an example of how to configure basic authorization policy properties:

```hcl
allow_invites_from                = "adminsAndGuestInviters" # Restrict who can invite external guests
allowed_to_use_sspr               = true                     # Allow users to reset their own password
guest_user_role                   = "restrictedGuestUser"    # Limit guest visibility into the directory
allowed_to_create_apps            = false                    # Prevent users from registering applications
allowed_to_create_tenants         = false                    # Prevent users from creating new tenants
allowed_to_create_security_groups = false                    # Prevent users from creating security groups
allow_user_apps_consent           = false                    # Require admin consent for application permissions
block_msol_powershell             = true                     # Block access to the deprecated MSOnline PowerShell module
```

## Configuring Access Reviews

The Module can currently create **single-stage** [Access Reviews](https://learn.microsoft.com/en-us/entra/id-governance/access-reviews-overview) only. Please also be aware that some Access Review features require a Microsoft Entra ID Governance or Microsoft Entra Suite license. See [License requirements](https://learn.microsoft.com/en-us/entra/id-governance/access-reviews-overview#license-requirements) for more details.

Access reviews are based on MS Graph queries, which can be quite complex. We have therefore provided a set of [query templates](./templates/README.md) for standard use-cases.

Here is an example of how to configure a one-time access review for group membership:

```hcl
access_reviews = {
  example_review = {
    display_name              = "Example Review U.S. Sales group"
    description_for_reviewers = "Please review if membership in the 'U.S. Sales' group is still required."
    description_for_admins    = "One-time self-review of U.S. Sales group membership."
    scope = {
      template = "users_assigned_to_group" # Using the template to check _any_ user assigned to a group
      template_vars = {
        group_id = "11111111-2222-3333-4444-555555555555" # specify the 'U.S. Sales' group object ID
      }
    }
    instance_enumeration_scope = {
      query = "/v1.0/groups/11111111-2222-3333-4444-555555555555" # scope the review to the 'U.S. Sales' group only
    }
    settings = {
      default_decision_enabled = true
      default_decision         = "Deny" # Remove users who did not complete the review from the group
      recurrence = { # Make this a one-time review in January 2026
        range = {
          start_date = "2026-01-01"
          end_date   = "2026-01-31"
          type       = "endDate"
        }
      }
    }
    additional_notification_recipients = [{
      notification_recipient_scope = {
        query = "/v1.0/users/66666666-7777-8888-9999-000000000000" # Object ID of a specific user to receive notifications in case the target group does not have an owner
      }
    }]
  }
}
```

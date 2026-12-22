# Update Entra ID tenant/organization properties
# see https://learn.microsoft.com/en-us/graph/api/organization-update
resource "msgraph_update_resource" "entra_organization_update" {
  url = "organization/${var.tenant_id}"

  body = {
    preferredLanguage    = var.organization_configuration.language
    defaultUsageLocation = var.organization_configuration.default_usage_location

    # Note: These notification email properties accept arrays but Microsoft Graph API only processes the first email address
    securityComplianceNotificationMails = [var.organization_configuration.notification_email]
    technicalNotificationMails          = [var.organization_configuration.notification_email]
    privacyProfile = {
      contactEmail = var.organization_configuration.privacy_contact_email
      statementUrl = var.organization_configuration.privacy_statement_url
    }
    marketingNotificationEmails = var.organization_configuration.marketing_notification_emails
  }



  response_export_values = {
    "all" = "@"
  }
}

# Update Entra ID authorization policy properties
# see https://learn.microsoft.com/en-us/graph/api/authorizationpolicy-update
resource "msgraph_update_resource" "entra_authorization_policy_update" {
  url = "policies/authorizationPolicy"

  body = {
    allowInvitesFrom                          = var.allow_invites_from
    allowedToUseSSPR                          = var.allowed_to_use_sspr
    allowEmailVerifiedUsersToJoinOrganization = false # Limited to recommended scenario ONLY. See https://learn.microsoft.com/en-us/azure/active-directory/external-identities/allow-email-verified-users-to-join
    allowUserConsentForRiskyApps              = var.allow_user_consent_for_risky_apps
    allowedToSignUpEmailVerifiedUsers         = var.allowed_to_sign_up_email_based_subscriptions
    blockMsolPowerShell                       = var.block_msol_powershell
    guestUserRoleId                           = local.guest_user_role_id[var.guest_user_role]
    defaultUserRolePermissions = {
      allowedToCreateApps           = var.allowed_to_create_apps
      allowedToCreateTenants        = var.allowed_to_create_tenants
      allowedToCreateSecurityGroups = var.allowed_to_create_security_groups

      # Configure how users consent to applications
      # see https://learn.microsoft.com/en-us/entra/identity/enterprise-apps/configure-user-consent
      permissionGrantPoliciesAssigned = var.allow_user_apps_consent ? local.permission_grant_policies_assigned_with_user_consent : var.permission_grant_policies_assigned
    }
  }

  response_export_values = {
    "all" = "@"
  }
}

# Before v0.5.0 the security defaults resource only existed when enabled
moved {
  from = msgraph_update_resource.entra_security_defaults_update[0]
  to   = msgraph_update_resource.entra_security_defaults_update
}

# Configure Entra ID security defaults
# see https://learn.microsoft.com/en-us/graph/api/identitysecuritydefaultsenforcementpolicy-update
resource "msgraph_update_resource" "entra_security_defaults_update" {
  url = "policies/identitySecurityDefaultsEnforcementPolicy"

  body = {
    isEnabled = var.enable_security_defaults
  }

  response_export_values = {
    "all" = "@"
  }
}

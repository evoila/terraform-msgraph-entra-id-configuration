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

# Configure Entra ID security defaults
# see https://learn.microsoft.com/en-us/graph/api/identitysecuritydefaultsenforcementpolicy-update
resource "msgraph_update_resource" "entra_security_defaults_update" {
  count = var.enable_security_defaults ? 1 : 0
  url   = "policies/identitySecurityDefaultsEnforcementPolicy"

  body = {
    isEnabled = var.enable_security_defaults
  }

  response_export_values = {
    "all" = "@"
  }
}

locals {
  # Supported authentication methods, keyed by their attribute name in var.authentication_methods_policy_configuration.
  # Per method: the Graph path segment under policies/authenticationMethodsPolicy/authenticationMethodConfigurations,
  # its `@odata.type`, and whether it supports group targeting (includeTargets/excludeTargets).
  authentication_methods = {
    # see https://learn.microsoft.com/en-us/graph/api/microsoftauthenticatorauthenticationmethodconfiguration-update
    microsoft_authenticator = {
      path            = "microsoftAuthenticator"
      odata_type      = "#microsoft.graph.microsoftAuthenticatorAuthenticationMethodConfiguration"
      group_targeting = false
    }
    # see https://learn.microsoft.com/en-us/graph/api/softwareoathauthenticationmethodconfiguration-update
    software_oath = {
      path            = "softwareOath"
      odata_type      = "#microsoft.graph.softwareOathAuthenticationMethodConfiguration"
      group_targeting = false
    }
    # see https://learn.microsoft.com/en-us/graph/api/smsauthenticationmethodconfiguration-update
    # Warning: SMS authentication method will be deprecated by 1st of February 2027. See https://www.microsoft.com/en-us/security/blog/2026/07/13/microsoft-entra-id-security-updates-passkeys-are-the-default-authentication-method-in-entra-id/
    sms = {
      path            = "sms"
      odata_type      = "#microsoft.graph.smsAuthenticationMethodConfiguration"
      group_targeting = true
    }
  }

  # Method-specific body fields (camelCase, as in the Graph API docs linked above), keyed like
  # local.authentication_methods. They are merged last into the request body, so a method can layer extra fields onto
  # its shared group targets, e.g.
  # `includeTargets = [for t in local.authentication_method_group_targets.<key>.includeTargets : merge(t, {...})]`.
  # Kept separate from local.authentication_methods so that doing so does not create a dependency cycle.
  authentication_method_extra_fields = {
    microsoft_authenticator = {}
    software_oath           = {}
    sms                     = {}
  }

  # Group targeting, built once for every method that supports it: each included/excluded group ID becomes a group
  # target with registration not required.
  authentication_method_group_targets = {
    for key, method in local.authentication_methods : key => {
      for body_field, input_field in { includeTargets = "included_groups", excludeTargets = "excluded_groups" } : body_field => [
        for group_id in var.authentication_methods_policy_configuration[key][input_field] : {
          id                     = group_id
          isRegistrationRequired = false
          targetType             = "group"
        }
      ]
    } if method.group_targeting
  }
}

# Configure the authentication methods, one instance per entry in local.authentication_methods
resource "msgraph_update_resource" "entra_authentication_method_configuration_update" {
  for_each = local.authentication_methods
  url      = "policies/authenticationMethodsPolicy/authenticationMethodConfigurations/${each.value.path}"

  body = merge(
    {
      "@odata.type" = each.value.odata_type
      state         = var.authentication_methods_policy_configuration[each.key].enabled ? "enabled" : "disabled"
    },
    lookup(local.authentication_method_group_targets, each.key, {}),
    local.authentication_method_extra_fields[each.key],
  )

  response_export_values = {
    "all" = "@"
  }
}

moved {
  from = msgraph_update_resource.entra_authentication_method_policy_microsoft_authenticator_update
  to   = msgraph_update_resource.entra_authentication_method_configuration_update["microsoft_authenticator"]
}

moved {
  from = msgraph_update_resource.entra_authentication_method_policy_software_oath_update
  to   = msgraph_update_resource.entra_authentication_method_configuration_update["software_oath"]
}

moved {
  from = msgraph_update_resource.entra_authentication_method_policy_sms_update
  to   = msgraph_update_resource.entra_authentication_method_configuration_update["sms"]
}


# Configure Email OTP authentication method
# see https://learn.microsoft.com/en-us/graph/api/emailauthenticationmethodconfiguration-update
resource "msgraph_update_resource" "entra_authentication_method_policy_email_update" {
  url = "policies/authenticationMethodsPolicy/authenticationMethodConfigurations/email"

  body = {
    "@odata.type"                = "#microsoft.graph.emailAuthenticationMethodConfiguration"
    state                        = var.authentication_methods_policy_configuration.email.enabled ? "enabled" : "disabled"
    allowExternalIdToUseEmailOtp = var.authentication_methods_policy_configuration.email.allow_external_id_to_use_email_otp
    includeTargets = [for group_id in var.authentication_methods_policy_configuration.email.included_groups : {
      id                     = group_id
      isRegistrationRequired = false
      targetType             = "group"
    }]
    excludeTargets = [for group_id in var.authentication_methods_policy_configuration.email.excluded_groups : {
      id                     = group_id
      isRegistrationRequired = false
      targetType             = "group"
    }]
  }

  response_export_values = {
    "all" = "@"
  }
}

# Configure FIDO2 authentication method
# see https://learn.microsoft.com/en-us/graph/api/fido2authenticationmethodconfiguration-update
resource "msgraph_update_resource" "entra_authentication_method_policy_fido2_update" {
  url = "policies/authenticationMethodsPolicy/authenticationMethodConfigurations/fido2"

  body = {
    "@odata.type"                    = "#microsoft.graph.fido2AuthenticationMethodConfiguration"
    state                            = var.authentication_methods_policy_configuration.fido2.enabled ? "enabled" : "disabled"
    isAttestationEnforced            = var.authentication_methods_policy_configuration.fido2.is_attestation_enforced
    isSelfServiceRegistrationAllowed = var.authentication_methods_policy_configuration.fido2.is_self_service_registration_allowed
    includeTargets = [for group_id in var.authentication_methods_policy_configuration.fido2.included_groups : {
      id                     = group_id
      isRegistrationRequired = false
      targetType             = "group"
      allowedPasskeyProfiles = [for profile in var.authentication_methods_policy_configuration.fido2.passkey_profiles : profile.id if contains(profile.groups, group_id)]
    }]
    excludeTargets = [for group_id in var.authentication_methods_policy_configuration.fido2.excluded_groups : {
      id                     = group_id
      isRegistrationRequired = false
      targetType             = "group"
    }]
    passkeyProfiles = [for profile in var.authentication_methods_policy_configuration.fido2.passkey_profiles : {
      id                     = profile.id
      name                   = profile.name
      passkeyTypes           = join(",", profile.passkey_types)
      attestationEnforcement = profile.attestation_enforcement
      keyRestrictions = {
        isEnforced      = profile.key_restrictions.is_enforced
        enforcementType = profile.key_restrictions.enforcement_type
        aaGuids         = profile.key_restrictions.aa_guids
      }
    }]
  }

  response_export_values = {
    "all" = "@"
  }
}

# Configure QR code PIN authentication method
# see https://learn.microsoft.com/en-us/graph/api/qrcodepinauthenticationmethodconfiguration-update
# Note: this is a tenant-level singleton - it is always updated (PATCH), never created. includeTargets is modelled as a
# relationship in the Graph API docs, but (as for email, FIDO2 and SMS) it is accepted in the same PATCH request.
resource "msgraph_update_resource" "entra_authentication_method_policy_qr_code_pin_update" {
  url = "policies/authenticationMethodsPolicy/authenticationMethodConfigurations/qrCodePin"

  body = {
    "@odata.type"                = "#microsoft.graph.qrCodePinAuthenticationMethodConfiguration"
    state                        = var.authentication_methods_policy_configuration.qr_code_pin.enabled ? "enabled" : "disabled"
    pinLength                    = var.authentication_methods_policy_configuration.qr_code_pin.pin_length
    standardQRCodeLifetimeInDays = var.authentication_methods_policy_configuration.qr_code_pin.standard_qr_code_lifetime_in_days
    includeTargets = [for group_id in var.authentication_methods_policy_configuration.qr_code_pin.included_groups : {
      id                     = group_id
      isRegistrationRequired = false
      targetType             = "group"
    }]
    excludeTargets = [for group_id in var.authentication_methods_policy_configuration.qr_code_pin.excluded_groups : {
      id                     = group_id
      isRegistrationRequired = false
      targetType             = "group"
    }]
  }

  response_export_values = {
    "all" = "@"
  }
}

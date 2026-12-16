# Shared behaviour of every authentication method configuration (Microsoft Authenticator, email, FIDO2, software
# OATH, SMS, QR code PIN): state mapping, defaults, `@odata.type`, URL and group targeting.
#
# These tests assert only on what is sent to Graph (the request body and URL) for a given input, so they describe
# behaviour independently of how the resources are structured internally. Method-specific fields (e.g. FIDO2 passkey
# profiles, QR code PIN length) are covered by the per-method test files.

variables {
  authentication_methods_policy_configuration = {
    microsoft_authenticator = {
      enabled = true
    }
    email = {
      enabled = true
      included_groups = [
        "11111111-2222-3333-4444-555555555555",
        "66666666-7777-8888-9999-000000000000"
      ]
      excluded_groups = [
        "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
      ]
    }
    fido2 = {
      enabled = true
      included_groups = [
        "11111111-2222-3333-4444-555555555555",
        "66666666-7777-8888-9999-000000000000"
      ]
      excluded_groups = [
        "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
      ]
    }
    software_oath = {
      enabled = true
    }
    sms = {
      enabled = true
      included_groups = [
        "11111111-2222-3333-4444-555555555555",
        "66666666-7777-8888-9999-000000000000"
      ]
      excluded_groups = [
        "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
      ]
    }
    qr_code_pin = {
      enabled = true
      included_groups = [
        "11111111-2222-3333-4444-555555555555",
        "66666666-7777-8888-9999-000000000000"
      ]
      excluded_groups = [
        "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
      ]
    }
  }
}

mock_provider "msgraph" {}

# Test case: every method with `enabled = true` is sent with state "enabled".
run "test_enabled_maps_to_enabled_state" {
  command = apply

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["microsoft_authenticator"].body.state == "enabled"
    error_message = "Microsoft Authenticator should be sent with state enabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["email"].body.state == "enabled"
    error_message = "Email OTP should be sent with state enabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.state == "enabled"
    error_message = "FIDO2 should be sent with state enabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["software_oath"].body.state == "enabled"
    error_message = "Software OATH should be sent with state enabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["sms"].body.state == "enabled"
    error_message = "SMS should be sent with state enabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.state == "enabled"
    error_message = "QR code PIN should be sent with state enabled"
  }
}

# Test case: every method with `enabled = false` is sent with state "disabled".
run "test_disabled_maps_to_disabled_state" {
  command = apply

  variables {
    authentication_methods_policy_configuration = {
      microsoft_authenticator = { enabled = false }
      email                   = { enabled = false }
      fido2                   = { enabled = false }
      software_oath           = { enabled = false }
      sms                     = { enabled = false }
      qr_code_pin             = { enabled = false }
    }
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["microsoft_authenticator"].body.state == "disabled"
    error_message = "Microsoft Authenticator should be sent with state disabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["email"].body.state == "disabled"
    error_message = "Email OTP should be sent with state disabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.state == "disabled"
    error_message = "FIDO2 should be sent with state disabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["software_oath"].body.state == "disabled"
    error_message = "Software OATH should be sent with state disabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["sms"].body.state == "disabled"
    error_message = "SMS should be sent with state disabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.state == "disabled"
    error_message = "QR code PIN should be sent with state disabled"
  }
}

# Test case: with every method block omitted, Microsoft Authenticator and FIDO2 default to enabled and the rest to
# disabled.
run "test_default_state_when_method_omitted" {
  command = apply

  variables {
    authentication_methods_policy_configuration = {}
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["microsoft_authenticator"].body.state == "enabled"
    error_message = "Microsoft Authenticator should default to enabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["email"].body.state == "disabled"
    error_message = "Email OTP should default to disabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.state == "enabled"
    error_message = "FIDO2 should default to enabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["software_oath"].body.state == "disabled"
    error_message = "Software OATH should default to disabled"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["sms"].body.state == "disabled"
    error_message = "SMS should default to disabled"
  }
  assert {
    condition     = length(msgraph_update_resource.entra_authentication_method_configuration_update["sms"].body.includeTargets) == 0 && length(msgraph_update_resource.entra_authentication_method_configuration_update["sms"].body.excludeTargets) == 0
    error_message = "SMS should have no include or exclude targets by default"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.state == "disabled"
    error_message = "QR code PIN should default to disabled"
  }
}

# Test case: each method targets its own Graph URL and sends its own `@odata.type`.
run "test_odata_type_and_url" {
  command = apply

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["microsoft_authenticator"].url == "policies/authenticationMethodsPolicy/authenticationMethodConfigurations/microsoftAuthenticator"
    error_message = "Microsoft Authenticator URL is wrong"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["microsoft_authenticator"].body["@odata.type"] == "#microsoft.graph.microsoftAuthenticatorAuthenticationMethodConfiguration"
    error_message = "Microsoft Authenticator @odata.type is wrong"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["email"].url == "policies/authenticationMethodsPolicy/authenticationMethodConfigurations/email"
    error_message = "Email OTP URL is wrong"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["email"].body["@odata.type"] == "#microsoft.graph.emailAuthenticationMethodConfiguration"
    error_message = "Email OTP @odata.type is wrong"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].url == "policies/authenticationMethodsPolicy/authenticationMethodConfigurations/fido2"
    error_message = "FIDO2 URL is wrong"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body["@odata.type"] == "#microsoft.graph.fido2AuthenticationMethodConfiguration"
    error_message = "FIDO2 @odata.type is wrong"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["software_oath"].url == "policies/authenticationMethodsPolicy/authenticationMethodConfigurations/softwareOath"
    error_message = "Software OATH URL is wrong"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["software_oath"].body["@odata.type"] == "#microsoft.graph.softwareOathAuthenticationMethodConfiguration"
    error_message = "Software OATH @odata.type is wrong"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["sms"].url == "policies/authenticationMethodsPolicy/authenticationMethodConfigurations/sms"
    error_message = "SMS URL is wrong"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["sms"].body["@odata.type"] == "#microsoft.graph.smsAuthenticationMethodConfiguration"
    error_message = "SMS @odata.type is wrong"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].url == "policies/authenticationMethodsPolicy/authenticationMethodConfigurations/qrCodePin"
    error_message = "QR code PIN URL is wrong"
  }
  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body["@odata.type"] == "#microsoft.graph.qrCodePinAuthenticationMethodConfiguration"
    error_message = "QR code PIN @odata.type is wrong"
  }
}

# Test case: for every targeting method, each included/excluded group becomes one target in input order, with group
# target type and registration not required.
run "test_group_targets" {
  command = apply

  # Email OTP
  assert {
    condition     = [for t in msgraph_update_resource.entra_authentication_method_configuration_update["email"].body.includeTargets : t.id] == ["11111111-2222-3333-4444-555555555555", "66666666-7777-8888-9999-000000000000"]
    error_message = "Email OTP should have one include target per included group, in order"
  }
  assert {
    condition     = alltrue([for t in msgraph_update_resource.entra_authentication_method_configuration_update["email"].body.includeTargets : t.targetType == "group" && t.isRegistrationRequired == false])
    error_message = "Email OTP include targets should be groups with registration not required"
  }
  assert {
    condition     = [for t in msgraph_update_resource.entra_authentication_method_configuration_update["email"].body.excludeTargets : t.id] == ["aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"]
    error_message = "Email OTP should have one exclude target per excluded group"
  }
  assert {
    condition     = alltrue([for t in msgraph_update_resource.entra_authentication_method_configuration_update["email"].body.excludeTargets : t.targetType == "group" && t.isRegistrationRequired == false])
    error_message = "Email OTP exclude targets should be groups with registration not required"
  }

  # FIDO2
  assert {
    condition     = [for t in msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.includeTargets : t.id] == ["11111111-2222-3333-4444-555555555555", "66666666-7777-8888-9999-000000000000"]
    error_message = "FIDO2 should have one include target per included group, in order"
  }
  assert {
    condition     = alltrue([for t in msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.includeTargets : t.targetType == "group" && t.isRegistrationRequired == false])
    error_message = "FIDO2 include targets should be groups with registration not required"
  }
  assert {
    condition     = [for t in msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.excludeTargets : t.id] == ["aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"]
    error_message = "FIDO2 should have one exclude target per excluded group"
  }
  assert {
    condition     = alltrue([for t in msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.excludeTargets : t.targetType == "group" && t.isRegistrationRequired == false])
    error_message = "FIDO2 exclude targets should be groups with registration not required"
  }

  # SMS
  assert {
    condition     = [for t in msgraph_update_resource.entra_authentication_method_configuration_update["sms"].body.includeTargets : t.id] == ["11111111-2222-3333-4444-555555555555", "66666666-7777-8888-9999-000000000000"]
    error_message = "SMS should have one include target per included group, in order"
  }
  assert {
    condition     = alltrue([for t in msgraph_update_resource.entra_authentication_method_configuration_update["sms"].body.includeTargets : t.targetType == "group" && t.isRegistrationRequired == false])
    error_message = "SMS include targets should be groups with registration not required"
  }
  assert {
    condition     = [for t in msgraph_update_resource.entra_authentication_method_configuration_update["sms"].body.excludeTargets : t.id] == ["aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"]
    error_message = "SMS should have one exclude target per excluded group"
  }
  assert {
    condition     = alltrue([for t in msgraph_update_resource.entra_authentication_method_configuration_update["sms"].body.excludeTargets : t.targetType == "group" && t.isRegistrationRequired == false])
    error_message = "SMS exclude targets should be groups with registration not required"
  }

  # QR code PIN
  assert {
    condition     = [for t in msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.includeTargets : t.id] == ["11111111-2222-3333-4444-555555555555", "66666666-7777-8888-9999-000000000000"]
    error_message = "QR code PIN should have one include target per included group, in order"
  }
  assert {
    condition     = alltrue([for t in msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.includeTargets : t.targetType == "group" && t.isRegistrationRequired == false])
    error_message = "QR code PIN include targets should be groups with registration not required"
  }
  assert {
    condition     = [for t in msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.excludeTargets : t.id] == ["aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"]
    error_message = "QR code PIN should have one exclude target per excluded group"
  }
  assert {
    condition     = alltrue([for t in msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.excludeTargets : t.targetType == "group" && t.isRegistrationRequired == false])
    error_message = "QR code PIN exclude targets should be groups with registration not required"
  }
}

# Test case: Microsoft Authenticator and software OATH send only state and type, with no targeting fields.
run "test_no_targeting_for_authenticator_and_software_oath" {
  command = apply

  assert {
    condition     = sort(keys(msgraph_update_resource.entra_authentication_method_configuration_update["microsoft_authenticator"].body)) == tolist(["@odata.type", "state"])
    error_message = "Microsoft Authenticator body should carry only @odata.type and state (no targeting fields)"
  }
  assert {
    condition     = sort(keys(msgraph_update_resource.entra_authentication_method_configuration_update["software_oath"].body)) == tolist(["@odata.type", "state"])
    error_message = "Software OATH body should carry only @odata.type and state (no targeting fields)"
  }
}

# Test case: the targeting methods send exactly the shared fields plus their own method-specific fields, nothing else.
run "test_body_fields_for_targeting_methods" {
  command = apply

  assert {
    condition     = sort(keys(msgraph_update_resource.entra_authentication_method_configuration_update["email"].body)) == tolist(["@odata.type", "allowExternalIdToUseEmailOtp", "excludeTargets", "includeTargets", "state"])
    error_message = "Email OTP body should carry only @odata.type, state, targets and allowExternalIdToUseEmailOtp"
  }
  assert {
    condition     = sort(keys(msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body)) == tolist(["@odata.type", "excludeTargets", "includeTargets", "isAttestationEnforced", "isSelfServiceRegistrationAllowed", "passkeyProfiles", "state"])
    error_message = "FIDO2 body should carry only @odata.type, state, targets, attestation, self-service registration and passkey profiles"
  }
  assert {
    condition     = sort(keys(msgraph_update_resource.entra_authentication_method_configuration_update["sms"].body)) == tolist(["@odata.type", "excludeTargets", "includeTargets", "state"])
    error_message = "SMS body should carry only @odata.type, state and targets"
  }
  assert {
    condition     = sort(keys(msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body)) == tolist(["@odata.type", "excludeTargets", "includeTargets", "pinLength", "standardQRCodeLifetimeInDays", "state"])
    error_message = "QR code PIN body should carry only @odata.type, state, targets, pinLength and standardQRCodeLifetimeInDays"
  }
}

# Test case: the authentication_method_configurations output exposes every method (SMS included), keyed by method.
run "test_authentication_method_configurations_output_covers_all_methods" {
  command = apply

  assert {
    condition     = length(output.authentication_method_configurations) == 6
    error_message = "authentication_method_configurations output should contain one entry per authentication method (six in total)"
  }
  assert {
    condition     = sort(keys(output.authentication_method_configurations)) == tolist(["email", "fido2", "microsoft_authenticator", "qr_code_pin", "sms", "software_oath"])
    error_message = "authentication_method_configurations output should be keyed by authentication method, SMS included"
  }
}

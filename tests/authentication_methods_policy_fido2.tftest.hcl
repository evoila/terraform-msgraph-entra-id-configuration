# FIDO2-specific behaviour: attestation, self-service registration, passkey profiles (incl. key restrictions) and the
# allowedPasskeyProfiles carried by each include target. State, `@odata.type`, URL and group targeting are covered by
# the shared suite in authentication_methods_policy.tftest.hcl.

variables {
  authentication_methods_policy_configuration = {
    fido2 = {
      enabled                              = true
      is_attestation_enforced              = true
      is_self_service_registration_allowed = false
      included_groups = [
        "11111111-2222-3333-4444-555555555555",
        "66666666-7777-8888-9999-000000000000"
      ]
      excluded_groups = ["aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"]
      passkey_profiles = [
        {
          id     = "00000000-0000-0000-0000-000000000001"
          name   = "Default passkey profile"
          groups = ["11111111-2222-3333-4444-555555555555"]
        },
        {
          id                      = "00000000-0000-0000-0000-000000000002"
          name                    = "Some other profile"
          groups                  = ["66666666-7777-8888-9999-000000000000", "11111111-2222-3333-4444-555555555555"]
          passkey_types           = ["deviceBound"]
          attestation_enforcement = "registrationOnly"
          key_restrictions = {
            is_enforced      = true
            enforcement_type = "block"
            aa_guids = [
              "2fc0579f-8113-47ea-b116-bb5a8db9202a",
              "d7781e5d-e353-46aa-afe2-3ca49f13332a",
            ]
          }
        },
      ]
    }
  }
}

mock_provider "msgraph" {}

# Test case: the configured attestation and self-service registration settings are sent as-is.
run "test_attestation_and_self_service_registration" {
  command = apply

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.isAttestationEnforced == true
    error_message = "isAttestationEnforced should match the configured is_attestation_enforced"
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.isSelfServiceRegistrationAllowed == false
    error_message = "isSelfServiceRegistrationAllowed should match the configured is_self_service_registration_allowed"
  }
}

# Test case: each include target carries the IDs of the passkey profiles whose groups contain it, in profile order;
# exclude targets carry no passkey profiles.
run "test_allowed_passkey_profiles_per_include_target" {
  command = apply

  assert {
    condition = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.includeTargets == [
      {
        id                     = "11111111-2222-3333-4444-555555555555"
        isRegistrationRequired = false
        targetType             = "group"
        allowedPasskeyProfiles = ["00000000-0000-0000-0000-000000000001", "00000000-0000-0000-0000-000000000002"]
      },
      {
        id                     = "66666666-7777-8888-9999-000000000000"
        isRegistrationRequired = false
        targetType             = "group"
        allowedPasskeyProfiles = ["00000000-0000-0000-0000-000000000002"]
      },
    ]
    error_message = "Each include target should be a group target carrying the passkey profiles assigned to its group, in profile order"
  }

  assert {
    condition = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.excludeTargets == [
      {
        id                     = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
        isRegistrationRequired = false
        targetType             = "group"
      },
    ]
    error_message = "Exclude targets should be plain group targets without allowedPasskeyProfiles"
  }
}

# Test case: passkey profiles are sent with their passkey types joined, attestation enforcement and key restrictions.
run "test_passkey_profiles" {
  command = apply

  assert {
    # Compared as JSON (the request body as sent), since the body's empty aaGuids list and the literal's empty tuple
    # differ in type.
    condition = jsonencode(msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.passkeyProfiles) == jsonencode([
      {
        id                     = "00000000-0000-0000-0000-000000000001"
        name                   = "Default passkey profile"
        passkeyTypes           = "deviceBound,synced"
        attestationEnforcement = "disabled"
        keyRestrictions = {
          isEnforced      = false
          enforcementType = "block"
          aaGuids         = []
        }
      },
      {
        id                     = "00000000-0000-0000-0000-000000000002"
        name                   = "Some other profile"
        passkeyTypes           = "deviceBound"
        attestationEnforcement = "registrationOnly"
        keyRestrictions = {
          isEnforced      = true
          enforcementType = "block"
          aaGuids = [
            "2fc0579f-8113-47ea-b116-bb5a8db9202a",
            "d7781e5d-e353-46aa-afe2-3ca49f13332a",
          ]
        }
      },
    ])
    error_message = "passkeyProfiles should mirror the configured passkey_profiles, with defaults applied to the first profile"
  }
}

# Test case: with no explicit configuration, attestation is not enforced, self-service registration is allowed and a
# single default passkey profile is assigned to the default "all_users" include target.
run "test_defaults" {
  command = apply

  variables {
    authentication_methods_policy_configuration = {
      fido2 = {}
    }
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.isAttestationEnforced == false
    error_message = "isAttestationEnforced should default to false"
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.isSelfServiceRegistrationAllowed == true
    error_message = "isSelfServiceRegistrationAllowed should default to true"
  }

  assert {
    condition     = [for p in msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.passkeyProfiles : p.id] == ["00000000-0000-0000-0000-000000000001"]
    error_message = "There should be exactly one default passkey profile with the fixed default id"
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["fido2"].body.includeTargets[0].allowedPasskeyProfiles == ["00000000-0000-0000-0000-000000000001"]
    error_message = "The default 'all_users' include target should carry the default passkey profile"
  }
}

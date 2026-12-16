# Email OTP-specific behaviour: the external ID setting. State, `@odata.type`, URL and group targeting are covered by
# the shared suite in authentication_methods_policy.tftest.hcl.

mock_provider "msgraph" {}

# Test case: the configured external ID setting is sent as allowExternalIdToUseEmailOtp.
run "test_allow_external_id_to_use_email_otp" {
  command = apply

  variables {
    authentication_methods_policy_configuration = {
      email = {
        allow_external_id_to_use_email_otp = "disabled"
      }
    }
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["email"].body.allowExternalIdToUseEmailOtp == "disabled"
    error_message = "allowExternalIdToUseEmailOtp should match the configured allow_external_id_to_use_email_otp"
  }
}

# Test case: with no explicit configuration, external ID usage is left at "default".
run "test_allow_external_id_to_use_email_otp_default" {
  command = apply

  variables {
    authentication_methods_policy_configuration = {
      email = {}
    }
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["email"].body.allowExternalIdToUseEmailOtp == "default"
    error_message = "allowExternalIdToUseEmailOtp should default to 'default'"
  }
}

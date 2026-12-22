mock_provider "msgraph" {
  mock_resource "msgraph_update_resource" {
    defaults = {
      url = "policies/identitySecurityDefaultsEnforcementPolicy"
      output = {
        all = { id = "00000000-0000-0000-0000-000000000005" }
      }
    }
  }
}

# The runs share one state: created as disabled, switched on, then switched off again.

# Test case: Security defaults disabled from the start => the setting is still sent
run "test_security_defaults_disabled" {
  command = apply

  variables {
    enable_security_defaults = false
  }

  assert {
    condition     = msgraph_update_resource.entra_security_defaults_update.body.isEnabled == false
    error_message = "Security defaults should be disabled"
  }

  assert {
    condition     = output.security_defaults_properties != null
    error_message = "The security_defaults_properties output should be populated when disabled"
  }
}

# Test case: Security defaults enabled
run "test_security_defaults_enabled" {
  command = apply

  variables {
    enable_security_defaults = true
  }

  assert {
    condition     = msgraph_update_resource.entra_security_defaults_update.body.isEnabled == true
    error_message = "Security defaults should be enabled"
  }

  assert {
    condition     = output.security_defaults_properties != null
    error_message = "The security_defaults_properties output should be populated when enabled"
  }
}

# Test case: Switching from true to false turns security defaults off
run "test_security_defaults_switched_off" {
  command = apply

  variables {
    enable_security_defaults = false
  }

  assert {
    condition     = msgraph_update_resource.entra_security_defaults_update.body.isEnabled == false
    error_message = "Switching to false should send isEnabled = false"
  }

  assert {
    condition     = output.security_defaults_properties != null
    error_message = "The security_defaults_properties output should stay populated after switching to false"
  }
}

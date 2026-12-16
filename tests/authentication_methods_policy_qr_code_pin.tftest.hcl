# QR code PIN-specific behaviour: PIN length, standard QR code lifetime and their validation boundaries. State,
# `@odata.type`, URL and group targeting are covered by the shared suite in authentication_methods_policy.tftest.hcl.

mock_provider "msgraph" {}

# Test case: the configured PIN length and lifetime are sent as pinLength and standardQRCodeLifetimeInDays.
run "test_pin_length_and_lifetime" {
  command = apply

  variables {
    authentication_methods_policy_configuration = {
      qr_code_pin = {
        pin_length                        = 10
        standard_qr_code_lifetime_in_days = 180
      }
    }
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.pinLength == 10
    error_message = "pinLength should match the configured pin_length"
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.standardQRCodeLifetimeInDays == 180
    error_message = "standardQRCodeLifetimeInDays should match the configured standard_qr_code_lifetime_in_days"
  }
}

# Test case: with no explicit configuration, PIN length and lifetime fall back to the API defaults.
run "test_pin_length_and_lifetime_defaults" {
  command = apply

  variables {
    authentication_methods_policy_configuration = {
      qr_code_pin = {}
    }
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.pinLength == 8
    error_message = "pinLength should default to 8"
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.standardQRCodeLifetimeInDays == 365
    error_message = "standardQRCodeLifetimeInDays should default to 365"
  }
}

# Test case: the inclusive upper bounds (20 digits, 395 days) are accepted.
run "valid_upper_bounds" {
  command = plan

  variables {
    authentication_methods_policy_configuration = {
      qr_code_pin = {
        pin_length                        = 20
        standard_qr_code_lifetime_in_days = 395
      }
    }
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.pinLength == 20 && msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.standardQRCodeLifetimeInDays == 395
    error_message = "pin_length 20 and standard_qr_code_lifetime_in_days 395 should be accepted"
  }
}

# Test case: the inclusive lower bounds (8 digits, 1 day) are accepted.
run "valid_lower_bounds" {
  command = plan

  variables {
    authentication_methods_policy_configuration = {
      qr_code_pin = {
        pin_length                        = 8
        standard_qr_code_lifetime_in_days = 1
      }
    }
  }

  assert {
    condition     = msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.pinLength == 8 && msgraph_update_resource.entra_authentication_method_configuration_update["qr_code_pin"].body.standardQRCodeLifetimeInDays == 1
    error_message = "pin_length 8 and standard_qr_code_lifetime_in_days 1 should be accepted"
  }
}

run "invalid_pin_length_too_short" {
  command = plan

  variables {
    authentication_methods_policy_configuration = {
      qr_code_pin = {
        pin_length = 7
      }
    }
  }

  expect_failures = [var.authentication_methods_policy_configuration]
}

run "invalid_pin_length_too_long" {
  command = plan

  variables {
    authentication_methods_policy_configuration = {
      qr_code_pin = {
        pin_length = 21
      }
    }
  }

  expect_failures = [var.authentication_methods_policy_configuration]
}

run "invalid_lifetime_zero" {
  command = plan

  variables {
    authentication_methods_policy_configuration = {
      qr_code_pin = {
        standard_qr_code_lifetime_in_days = 0
      }
    }
  }

  expect_failures = [var.authentication_methods_policy_configuration]
}

run "invalid_lifetime_too_long" {
  command = plan

  variables {
    authentication_methods_policy_configuration = {
      qr_code_pin = {
        standard_qr_code_lifetime_in_days = 396
      }
    }
  }

  expect_failures = [var.authentication_methods_policy_configuration]
}

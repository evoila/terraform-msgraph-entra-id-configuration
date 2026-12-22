# Multi-step tests: each run applies on top of the state left by the previous one.

variables {
  tenant_id = "11111111-2222-3333-4444-555555555555"
  organization_configuration = {
    notification_email = "jane.doe@contoso.com"
  }
}

mock_provider "msgraph" {
  mock_data "msgraph_resource" {
    defaults = {
      output = {
        all           = { value = [] }
        service_plans = []
      }
    }
  }
  mock_resource "msgraph_resource_action" {
    defaults = {
      output = {
        all = { invitedUser = { id = "22222222-3333-4444-5555-666666666666" } }
      }
    }
  }
}

run "invite_user" {
  command = apply

  variables {
    users = {
      guest = {
        display_name = "Guest User"
        invitation = {
          invited_user_email_address = "guest.user@example.com"
        }
      }
    }
  }

  assert {
    condition     = msgraph_resource_action.user_invitations["guest"].body.invitedUserDisplayName == "Guest User"
    error_message = "The invitation must be sent with the configured display name."
  }
}

run "rename_invited_user" {
  command = apply

  variables {
    users = {
      guest = {
        display_name = "Renamed Guest"
        invitation = {
          invited_user_email_address = "guest.user@example.com"
        }
      }
    }
  }

  assert {
    condition     = msgraph_resource_action.user_invitations["guest"].body.invitedUserDisplayName == "Guest User"
    error_message = "A rename must leave the sent invitation unchanged, so it is not sent again."
  }

  assert {
    condition     = msgraph_update_resource.user_properties["guest"].body.displayName == "Renamed Guest"
    error_message = "A rename must still reach the account through the user property update."
  }
}

run "change_invited_email_address" {
  command = apply

  variables {
    users = {
      guest = {
        display_name = "Renamed Guest"
        invitation = {
          invited_user_email_address = "new.address@example.com"
        }
      }
    }
  }

  assert {
    condition     = msgraph_resource_action.user_invitations["guest"].body.invitedUserEmailAddress == "new.address@example.com"
    error_message = "A changed email address must invite the new address."
  }
}

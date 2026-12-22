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

  assert {
    condition     = msgraph_resource_action.user_deletions["guest"].resource_url == "users/22222222-3333-4444-5555-666666666666"
    error_message = "Removing an invited user must delete the account the invitation returned, not the invitation."
  }

  assert {
    condition     = msgraph_resource_action.user_deletions["guest"].method == "DELETE" && msgraph_resource_action.user_deletions["guest"].when == "destroy"
    error_message = "The account must be deleted only when the invited user is destroyed."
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

# The invitation is replaced without a changed email address, as `-replace` would do. The overridden ID makes a
# replaced deletion action visible: it would take over the new ID, after deleting the account it targeted before.
run "replace_invitation_without_email_change" {
  command = apply

  plan_options {
    replace = [msgraph_resource_action.user_invitations["guest"]]
  }

  override_resource {
    target = msgraph_resource_action.user_invitations
    values = {
      output = {
        all = { invitedUser = { id = "33333333-4444-5555-6666-777777777777" } }
      }
    }
  }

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
    condition     = msgraph_resource_action.user_deletions["guest"].resource_url == "users/22222222-3333-4444-5555-666666666666"
    error_message = "Only a changed email address may replace the deletion action, because replacing it deletes the account."
  }
}

# Invites go to the same mailbox whatever the case or surrounding spaces of its address, so a replacement would
# delete the account that the new invitation returns.
run "recase_invited_email_address" {
  command = apply

  override_resource {
    target = msgraph_resource_action.user_invitations
    values = {
      output = {
        all = { invitedUser = { id = "33333333-4444-5555-6666-777777777777" } }
      }
    }
  }

  variables {
    users = {
      guest = {
        display_name = "Renamed Guest"
        invitation = {
          invited_user_email_address = " Guest.User@Example.com "
        }
      }
    }
  }

  assert {
    condition     = msgraph_resource_action.user_deletions["guest"].resource_url == "users/22222222-3333-4444-5555-666666666666"
    error_message = "A change of case or surrounding spaces in the email address must not replace the deletion action."
  }
}

run "change_invited_email_address" {
  command = apply

  override_resource {
    target = msgraph_resource_action.user_invitations
    values = {
      output = {
        all = { invitedUser = { id = "44444444-5555-6666-7777-888888888888" } }
      }
    }
  }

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

  assert {
    condition     = msgraph_resource_action.user_deletions["guest"].resource_url == "users/44444444-5555-6666-7777-888888888888"
    error_message = "A changed email address must replace the deletion action, so that it targets the new account."
  }
}

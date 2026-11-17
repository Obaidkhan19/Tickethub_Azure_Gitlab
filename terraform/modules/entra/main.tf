data "azuread_client_config" "current" {}

resource "random_uuid" "scope" {}

# One app registration serves two purposes: users sign in to the frontend (OpenID Connect),
# and the frontend calls the API with an access token for the scope exposed here.
resource "azuread_application" "this" {
  display_name     = var.display_name
  sign_in_audience = "AzureADMyOrg" # only users of your own tenant
  owners           = [data.azuread_client_config.current.object_id, var.user_object_id]

  lifecycle {
    ignore_changes = [identifier_uris]
  }

  api {
    requested_access_token_version = 2

    oauth2_permission_scope {
      id                         = random_uuid.scope.result
      value                      = "access_as_user"
      type                       = "User"
      enabled                    = true
      admin_consent_display_name = "Access TicketHub API"
      admin_consent_description  = "Allow the app to call the TicketHub API on behalf of the signed-in user."
      user_consent_display_name  = "Access TicketHub API"
      user_consent_description   = "Allow the app to call the TicketHub API on your behalf."
    }
  }

  web {
    redirect_uris = ["https://${var.app_host}/signin-oidc"]
    logout_url    = "https://${var.app_host}/signout-oidc"

    implicit_grant {
      access_token_issuance_enabled = false
      id_token_issuance_enabled     = false
    }
  }

  required_resource_access {
    resource_app_id = "00000003-0000-0000-c000-000000000000" # Microsoft Graph

    resource_access {
      id   = "e1fe6dd8-ba31-4d61-89e7-88639da4683d" # User.Read (delegated)
      type = "Scope"
    }
  }
}

resource "azuread_application_identifier_uri" "this" {
  application_id = azuread_application.this.id
  identifier_uri = "api://${azuread_application.this.client_id}"
}

resource "azuread_service_principal" "this" {
  client_id = azuread_application.this.client_id
  owners    = [data.azuread_client_config.current.object_id, var.user_object_id]

  lifecycle {
    ignore_changes = [owners]
  }
}

resource "azuread_application_password" "this" {
  application_id    = azuread_application.this.id
  display_name      = "frontend-secret"
  end_date_relative = "${var.secret_validity_hours}h"
}

data "azurerm_policy_definition" "allowed_locations" {
  display_name = "Allowed locations"
}

data "azurerm_policy_definition" "require_tag" {
  display_name = "Require a tag on resources"
}

resource "azurerm_resource_group_policy_assignment" "allowed_locations" {
  name                 = "allowed-locations"
  resource_group_id    = var.resource_group_id
  policy_definition_id = data.azurerm_policy_definition.allowed_locations.id
  display_name         = "TicketHub: allowed locations"

  parameters = jsonencode({
    listOfAllowedLocations = { value = var.allowed_locations }
  })
}

resource "azurerm_resource_group_policy_assignment" "require_tag" {
  for_each = toset(var.required_tags)

  name                 = "require-tag-${each.key}"
  resource_group_id    = var.resource_group_id
  policy_definition_id = data.azurerm_policy_definition.require_tag.id
  display_name         = "TicketHub: require tag ${each.key}"
  not_scopes           = var.excluded_resource_ids

  parameters = jsonencode({
    tagName = { value = each.key }
  })
}

# Defender for Cloud free tier: foundational cloud security posture management (no per-resource cost).
resource "azurerm_security_center_subscription_pricing" "cspm" {
  count = var.enable_defender_free ? 1 : 0

  tier          = "Free"
  resource_type = "CloudPosture"
}

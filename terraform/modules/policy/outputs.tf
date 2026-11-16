output "assignment_ids" {
  description = "IDs of the policy assignments."
  value = concat(
    [azurerm_resource_group_policy_assignment.allowed_locations.id],
    [for a in azurerm_resource_group_policy_assignment.require_tag : a.id]
  )
}

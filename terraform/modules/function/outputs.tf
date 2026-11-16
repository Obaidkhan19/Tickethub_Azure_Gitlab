output "name" {
  description = "Function App name (used by the pipeline to deploy the zip package)."
  value       = azurerm_function_app_flex_consumption.this.name
}

output "principal_id" {
  description = "Managed identity object ID of the Function App."
  value       = azurerm_function_app_flex_consumption.this.identity[0].principal_id
}

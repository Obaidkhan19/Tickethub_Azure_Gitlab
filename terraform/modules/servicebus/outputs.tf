output "id" {
  description = "Namespace resource ID."
  value       = azurerm_servicebus_namespace.this.id
}

output "fqdn" {
  description = "Fully qualified namespace used by passwordless clients."
  value       = "${azurerm_servicebus_namespace.this.name}.servicebus.windows.net"
}

output "queue_name" {
  description = "Booking queue name."
  value       = azurerm_servicebus_queue.bookings.name
}

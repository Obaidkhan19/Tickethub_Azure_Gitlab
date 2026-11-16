resource "azurerm_servicebus_namespace" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "Basic" # COST: cheapest tier, queues are enough (no topics needed)
  # Passwordless only: callers use managed identities with Data Sender / Data Receiver roles.
  local_auth_enabled  = false
  minimum_tls_version = "1.2"
  tags                = var.tags
}

resource "azurerm_servicebus_queue" "bookings" {
  name         = var.queue_name
  namespace_id = azurerm_servicebus_namespace.this.id

  max_delivery_count = 5 # after 5 failed attempts the message goes to the dead-letter queue
  lock_duration      = "PT1M"
}

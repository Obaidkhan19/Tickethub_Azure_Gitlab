resource "azurerm_log_analytics_workspace" "this" {
  name                = "log-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "PerGB2018"
  retention_in_days   = 30  # COST: 30 days is included
  daily_quota_gb      = 0.5 # COST: hard cap on ingestion
  tags                = var.tags
}

resource "azurerm_application_insights" "this" {
  name                = "appi-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  workspace_id        = azurerm_log_analytics_workspace.this.id
  application_type    = "web"
  tags                = var.tags
}

resource "azurerm_monitor_action_group" "email" {
  name                = "ag-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  short_name          = "tickethub"
  tags                = var.tags

  email_receiver {
    name                    = "owner"
    email_address           = var.alert_email
    use_common_alert_schema = true
  }
}

# Azure Monitor metric alert on a platform metric of the AKS cluster (no Container Insights needed).
resource "azurerm_monitor_metric_alert" "aks_node_cpu" {
  name                = "alert-${var.name_prefix}-aks-node-cpu"
  resource_group_name = var.resource_group_name
  scopes              = [var.aks_id]
  description         = "AKS node CPU above 80% for 15 minutes"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.ContainerService/managedClusters"
    metric_name      = "node_cpu_usage_percentage"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }

  action {
    action_group_id = azurerm_monitor_action_group.email.id
  }
}

# Warns before the free SQL allowance is gone (the database would auto-pause until next month).
resource "azurerm_monitor_metric_alert" "sql_free_amount" {
  count = var.enable_sql_free_alert ? 1 : 0

  name                = "alert-${var.name_prefix}-sql-free-amount"
  resource_group_name = var.resource_group_name
  scopes              = [var.sql_database_id]
  description         = "Less than 10,000 free vCore seconds left this month"
  severity            = 3
  frequency           = "PT1H"
  window_size         = "PT6H"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.Sql/servers/databases"
    metric_name      = "free_amount_remaining"
    aggregation      = "Minimum"
    operator         = "LessThan"
    threshold        = 10000
  }

  action {
    action_group_id = azurerm_monitor_action_group.email.id
  }
}

resource "azurerm_consumption_budget_subscription" "this" {
  count = var.create_budget ? 1 : 0

  name            = "budget-tickethub"
  subscription_id = "/subscriptions/${var.subscription_id}"
  amount          = var.budget_amount
  time_grain      = "Monthly"

  time_period {
    start_date = var.budget_start_date
  }

  notification {
    enabled        = true
    threshold      = 50
    operator       = "GreaterThan"
    threshold_type = "Actual"
    contact_emails = [var.alert_email]
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    threshold_type = "Actual"
    contact_emails = [var.alert_email]
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    threshold_type = "Forecasted"
    contact_emails = [var.alert_email]
  }
}

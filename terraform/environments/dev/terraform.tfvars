environment    = "dev"
location       = "germanywestcentral"
aks_vm_size    = "Standard_D2s_v7" # COST: ~55 EUR/month if left running. Destroy when not demoing.
aks_node_count = 2

budget_amount                 = 20
manage_subscription_resources = true # budget + Defender plan live in dev only
use_sql_free_offer            = true
create_entra_app              = true

# Not committed: pass owner and alert_email as TF_VAR_owner / TF_VAR_alert_email (GitLab CI/CD variables).


set -euo pipefail

: "${GITLAB_PROJECT_PATH:?Set GITLAB_PROJECT_PATH, e.g. mygroup/tickethub}"
LOCATION="${LOCATION:-westeurope}"
GITLAB_URL="${GITLAB_URL:-https://gitlab.com}"
BRANCH="${BRANCH:-main}"
STATE_RG="${STATE_RG:-rg-tickethub-tfstate}"
APP_NAME="${APP_NAME:-sp-tickethub-gitlab}"
STATE_SA="${STATE_SA:-sttfstate$(openssl rand -hex 4)}"   # globally unique, lowercase

SUB_ID="$(az account show --query id -o tsv)"
TENANT_ID="$(az account show --query tenantId -o tsv)"
echo "Subscription: $SUB_ID   Tenant: $TENANT_ID"

echo "==> Terraform state storage ($STATE_SA)"
az group create -n "$STATE_RG" -l "$LOCATION" --tags project=tickethub purpose=tfstate -o none
az storage account create -n "$STATE_SA" -g "$STATE_RG" -l "$LOCATION" --sku Standard_LRS \
  --min-tls-version TLS1_2 --allow-blob-public-access false -o none
# container-rm uses the management plane, so Owner is enough (no data-plane role needed yet)
az storage container-rm create --storage-account "$STATE_SA" -g "$STATE_RG" -n tfstate -o none

echo "==> App registration and service principal for GitLab CI"
APP_ID="$(az ad app list --display-name "$APP_NAME" --query '[0].appId' -o tsv)"
if [[ -z "$APP_ID" ]]; then
  APP_ID="$(az ad app create --display-name "$APP_NAME" --query appId -o tsv)"
fi
az ad sp show --id "$APP_ID" >/dev/null 2>&1 || az ad sp create --id "$APP_ID" -o none
SP_OBJECT_ID="$(az ad sp show --id "$APP_ID" --query id -o tsv)"

echo "==> Federated credential: GitLab OIDC for branch '$BRANCH' (no client secret is created)"
# GitLab ID token claims: iss = GitLab URL, sub = project_path:<path>:ref_type:branch:ref:<branch>
cat > /tmp/fic.json <<JSON
{
  "name": "gitlab-${BRANCH}",
  "issuer": "${GITLAB_URL}",
  "subject": "project_path:${GITLAB_PROJECT_PATH}:ref_type:branch:ref:${BRANCH}",
  "audiences": ["api://AzureADTokenExchange"]
}
JSON
if ! az ad app federated-credential list --id "$APP_ID" --query "[?name=='gitlab-${BRANCH}']" -o tsv | grep -q .; then
  az ad app federated-credential create --id "$APP_ID" --parameters /tmp/fic.json -o none
fi
rm -f /tmp/fic.json

echo "==> Azure role assignments"
SCOPE="/subscriptions/$SUB_ID"
for ROLE in "Contributor" "User Access Administrator" "Resource Policy Contributor" "Security Admin"; do
  az role assignment create --assignee-object-id "$SP_OBJECT_ID" --assignee-principal-type ServicePrincipal \
    --role "$ROLE" --scope "$SCOPE" -o none 2>/dev/null || echo "   (already assigned: $ROLE)"
done
STATE_SA_ID="$(az storage account show -n "$STATE_SA" -g "$STATE_RG" --query id -o tsv)"
az role assignment create --assignee-object-id "$SP_OBJECT_ID" --assignee-principal-type ServicePrincipal \
  --role "Storage Blob Data Contributor" --scope "$STATE_SA_ID" -o none 2>/dev/null || echo "   (already assigned: Storage Blob Data Contributor)"

echo "==> Microsoft Graph permission so Terraform can create the TicketHub Entra app"
# Application.ReadWrite.OwnedBy (application permission): the SP can manage only apps it created.
az ad app permission add --id "$APP_ID" --api 00000003-0000-0000-c000-000000000000 \
  --api-permissions 18a4783c-866b-4cc7-a460-3d5e5662c884=Role -o none
if az ad app permission admin-consent --id "$APP_ID" -o none 2>/dev/null; then
  echo "   admin consent granted"
else
  echo "   !! Could not grant admin consent. Ask a Global Administrator to grant it:"
  echo "      Entra admin center > App registrations > $APP_NAME > API permissions > Grant admin consent"
  echo "      (or run Terraform with create_entra_app = false)"
fi

cat <<OUT

============================================================================================
Add these in GitLab: Settings > CI/CD > Variables
============================================================================================
AZURE_CLIENT_ID        = $APP_ID
AZURE_TENANT_ID        = $TENANT_ID
AZURE_SUBSCRIPTION_ID  = $SUB_ID
TF_STATE_RG            = $STATE_RG
TF_STATE_SA            = $STATE_SA
TF_VAR_owner           = <your name>                     (plain variable)
TF_VAR_alert_email     = <your e-mail>                   (plain variable)
GRAFANA_ADMIN_PASSWORD = <choose a password>             (Masked)
# Only if the GitLab project is private (read_repository deploy token for Argo CD):
GITOPS_REPO_USERNAME   = <deploy token username>
GITOPS_REPO_TOKEN      = <deploy token>                  (Masked)
============================================================================================
OUT

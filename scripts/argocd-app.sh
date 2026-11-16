
set -euo pipefail
: "${ENV_NAME:?}" "${IMAGE_TAG:?}" "${REPO_URL:?}" "${REVISION:?}"

kubectl apply -f - <<YAML
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: tickethub-${ENV_NAME}
  namespace: argocd
  finalizers:
    - resources-finalizer.argocd.argoproj.io
spec:
  project: default
  source:
    repoURL: ${REPO_URL}
    targetRevision: ${REVISION}
    path: helm/tickethub
    helm:
      valueFiles:
        - values.yaml
        - values-${ENV_NAME}.yaml
      valuesObject:
        image:
          registry: ${TFO_ACR_LOGIN_SERVER}
          tag: "${IMAGE_TAG}"
        ingress:
          host: ${TFO_INGRESS_HOST}
        azure:
          tenantId: ${TFO_TENANT_ID}
          keyVaultUri: ${TFO_KEY_VAULT_URI}
          serviceBusNamespace: ${TFO_SERVICE_BUS_FQDN}
          blobEndpoint: ${TFO_BLOB_ENDPOINT}
          entraClientId: ${TFO_ENTRA_CLIENT_ID}
          entraApiScope: ${TFO_ENTRA_API_SCOPE}
          workloadIdentityClientId: ${TFO_WORKLOAD_IDENTITY_CLIENT_ID}
  destination:
    server: https://kubernetes.default.svc
    namespace: tickethub
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=false
YAML

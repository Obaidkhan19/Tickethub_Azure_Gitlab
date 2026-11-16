# TicketHub: event ticket booking on Azure (DevOps project)

A small ticket booking system that runs on a **free Azure account** and shows a complete Azure DevOps toolchain:
Terraform, AKS, GitLab CI/CD with passwordless OIDC, Argo CD (GitOps), Helm, Ansible, Key Vault with workload
identity, and Prometheus/Grafana/Loki. Everything is created by the pipeline; there is nothing to click in the portal.

## What it does

* **Frontend** (ASP.NET Core Razor Pages, .NET 8): event list, event details, book tickets, my bookings. Sign in with Microsoft Entra ID.
* **API** (ASP.NET Core): `GET /events`, `GET /events/{id}`, `POST /bookings`, `GET /bookings`, `GET /health`, plus event image upload/serve (Blob Storage). EF Core + Azure SQL, Application Insights, Prometheus metrics.
* **Worker** (Azure Function, isolated .NET 8): Service Bus queue trigger, marks the booking *Confirmed* and sends an e-mail (Azure Communication Services).

Architecture diagram and flows: [docs/architecture.md](docs/architecture.md).

```mermaid
flowchart LR
  U([User]) --> I[NGINX Ingress] --> F[Frontend] --> A[API]
  F -. login .-> E[Entra ID]
  A --> S[(Azure SQL)]
  A --> Q[[Service Bus]] --> W[Azure Function] --> S
  W --> M[Communication Services e-mail]
  A --> B[(Blob Storage)]
  G[GitLab CI/CD] -->|Terraform, OIDC| Azure
  G -->|images| R[(ACR)]
  G -->|Application| X[Argo CD] -->|Helm chart| K[AKS]
```

## Repository layout

```
tickethub/
  src/            Shared (EF model + migrations), Api, Frontend, Worker.Function, Tests (xUnit)
  docker-compose.yml        local test stack (SQL Server, Azurite, API, frontend)
  terraform/      modules/ (network, acr, aks, sql, servicebus, storage, function, monitoring, policy,
                  keyvault, workload_identity, communication, entra) + environments/{dev,prod}
  ansible/        roles: namespaces, monitoring, logging (Loki), ingress_nginx, argocd
  helm/tickethub/ chart + values.yaml, values-dev.yaml, values-prod.yaml
  scripts/        bootstrap.sh, tf-outputs.sh, argocd-app.sh, wait-for-argocd.sh, smoke-test.sh
  .gitlab-ci.yml  the pipeline
  docs/           architecture, cost notes, decisions
```

## Prerequisites

* An Azure subscription (free account is fine) and permission to be **Owner** on it.
* A GitLab project (gitlab.com works; shared runners are used).
* Locally: Azure CLI (`az`), `git`. Optional: .NET 8 SDK, Docker.
* A Microsoft Entra tenant where you can grant admin consent once (your own tenant works).

## Setup (one time)

1. **Create the GitLab project** and push this repository to the `main` branch.
2. **Run the bootstrap script** (Azure Cloud Shell or your laptop, after `az login`):

   ```bash
   GITLAB_PROJECT_PATH=<group>/<project> ./scripts/bootstrap.sh
   ```

   It creates the Terraform state storage account, an app registration for GitLab with a **federated credential**
   (no secret), the role assignments Terraform needs, and the Graph permission for creating the Entra app. If it cannot
   grant admin consent itself, it tells you where to click. Self-managed GitLab: also set `GITLAB_URL`.
3. **Add the CI/CD variables** that the script prints (GitLab: *Settings, CI/CD, Variables*):

   | Variable                                                            | Meaning                                                                 |
   | ------------------------------------------------------------------- | ----------------------------------------------------------------------- |
   | `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` | Identity GitLab logs in as (no password)                                |
   | `TF_STATE_RG`, `TF_STATE_SA`                                    | Terraform state location                                                |
   | `TF_VAR_owner`, `TF_VAR_alert_email`                            | Owner tag, address for alerts and budget                                |
   | `GRAFANA_ADMIN_PASSWORD`                                          | Grafana admin password (mask it)                                        |
   | `GITOPS_REPO_USERNAME`, `GITOPS_REPO_TOKEN`                     | Only for a private project: read-only deploy token so Argo CD can clone |
4. (Optional) Run `dotnet restore` once and commit the generated `packages.lock.json` files so GitLab Dependency Scanning can read NuGet versions.

## Run the pipeline

Push to `main`. The pipeline runs these stages:

| Stage     | What happens                                                                                                                    |
| --------- | ------------------------------------------------------------------------------------------------------------------------------- |
| build     | `dotnet build` of the solution, publish of the function, Docker images pushed to the GitLab registry                          |
| test      | xUnit tests                                                                                                                     |
| scan      | GitLab SAST, Secret Detection, Dependency Scanning, Trivy image scan, Checkov, `terraform fmt`/`validate`, ansible-lint     |
| infra     | `terraform plan` (automatic) then `apply:dev` (**manual**)                                                            |
| push      | images copied to ACR with the commit SHA tag (`az acr import`), Function App zip deploy                                       |
| configure | Ansible: ingress, Prometheus/Grafana, Loki, Argo CD (automatic when `ansible/` changes, otherwise manual)                     |
| deploy    | `helm lint`, Argo CD Application, wait for Synced/Healthy, smoke test. `deploy:dev` is automatic, `deploy:prod` is manual |
| destroy   | `destroy:dev` / `destroy:prod` (**manual**)                                                                           |

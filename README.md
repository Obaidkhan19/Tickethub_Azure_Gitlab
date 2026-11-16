# TicketHub: event ticket booking on Azure (DevOps project)

A small ticket booking system that runs on a **free Azure account** and shows a complete Azure DevOps toolchain:
Terraform, AKS, GitLab CI/CD with passwordless OIDC, Argo CD (GitOps), Helm, Ansible, Key Vault with workload
identity, and Prometheus/Grafana/Loki. Everything is created by the pipeline; there is nothing to click in the portal.

## What it does

* **Frontend** (ASP.NET Core Razor Pages, .NET 8): event list, event details, book tickets, my bookings. Sign in with Microsoft Entra ID.
* **API** (ASP.NET Core): `GET /events`, `GET /events/{id}`, `POST /bookings`, `GET /bookings`, `GET /health`, plus event image upload/serve (Blob Storage). EF Core + Azure SQL, Application Insights, Prometheus metrics.
* **Worker** (Azure Function, isolated .NET 8): Service Bus queue trigger, marks the booking *Confirmed* and sends an e-mail (Azure Communication Services).


glpat-y9mA1WL_o0b4dUeZ82mv9mM6MQpvOjEKdTpxZzZueA8.01.170bw64xx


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

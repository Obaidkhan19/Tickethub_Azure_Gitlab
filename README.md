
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

tickethub

## Getting started

To make it easy for you to get started with GitLab, here's a list of recommended next steps.

Already a pro? Just edit this README.md and make it your own. Want to make it easy? [Use the template at the bottom](#editing-this-readme)!

## Add your files

* [Create](https://docs.gitlab.com/user/project/repository/web_editor/#create-a-file) or [upload](https://docs.gitlab.com/user/project/repository/web_editor/#upload-a-file) files
* [Add files using the command line](https://docs.gitlab.com/topics/git/add_files/#add-files-to-a-git-repository) or push an existing Git repository with the following command:

```
cd existing_repo
git remote add origin https://gitlab.com/obaid-group1404346/tickethub.git
git branch -M main
git push -uf origin main
```

## Integrate with your tools

* [Set up project integrations](https://gitlab.com/obaid-group1404346/tickethub/-/settings/integrations)

## Collaborate with your team

* [Invite team members and collaborators](https://docs.gitlab.com/user/project/members/)
* [Create a new merge request](https://docs.gitlab.com/user/project/merge_requests/creating_merge_requests/)
* [Automatically close issues from merge requests](https://docs.gitlab.com/user/project/issues/managing_issues/#closing-issues-automatically)
* [Enable merge request approvals](https://docs.gitlab.com/user/project/merge_requests/approvals/)
* [Set auto-merge](https://docs.gitlab.com/user/project/merge_requests/auto_merge/)

## Test and Deploy

Use the built-in continuous integration in GitLab.

* [Get started with GitLab CI/CD](https://docs.gitlab.com/ci/quick_start/)
* [Analyze your code for known vulnerabilities with Static Application Security Testing (SAST)](https://docs.gitlab.com/user/application_security/sast/)
* [Deploy to Kubernetes, Amazon EC2, or Amazon ECS using Auto Deploy](https://docs.gitlab.com/topics/autodevops/requirements/)
* [Use pull-based deployments for improved Kubernetes management](https://docs.gitlab.com/user/clusters/agent/)
* [Set up protected environments](https://docs.gitlab.com/ci/environments/protected_environments/)

---

# Editing this README

When you're ready to make this README your own, just edit this file and use the handy template below (or feel free to structure it however you want - this is just a starting point!). Thanks to [makeareadme.com](https://www.makeareadme.com/) for this template.

## Suggestions for a good README

Every project is different, so consider which of these sections apply to yours. The sections used in the template are suggestions for most open source projects. Also keep in mind that while a README can be too long and detailed, too long is better than too short. If you think your README is too long, consider utilizing another form of documentation rather than cutting out information.

## Name

Choose a self-explaining name for your project.

## Description

Let people know what your project can do specifically. Provide context and add a link to any reference visitors might be unfamiliar with. A list of Features or a Background subsection can also be added here. If there are alternatives to your project, this is a good place to list differentiating factors.

## Badges

On some READMEs, you may see small images that convey metadata, such as whether or not all the tests are passing for the project. You can use Shields to add some to your README. Many services also have instructions for adding a badge.

## Visuals

Depending on what you are making, it can be a good idea to include screenshots or even a video (you'll frequently see GIFs rather than actual videos). Tools like ttygif can help, but check out Asciinema for a more sophisticated method.

## Installation

Within a particular ecosystem, there may be a common way of installing things, such as using Yarn, NuGet, or Homebrew. However, consider the possibility that whoever is reading your README is a novice and would like more guidance. Listing specific steps helps remove ambiguity and gets people to using your project as quickly as possible. If it only runs in a specific context like a particular programming language version or operating system or has dependencies that have to be installed manually, also add a Requirements subsection.

## Usage

Use examples liberally, and show the expected output if you can. It's helpful to have inline the smallest example of usage that you can demonstrate, while providing links to more sophisticated examples if they are too long to reasonably include in the README.

## Support

Tell people where they can go to for help. It can be any combination of an issue tracker, a chat room, an email address, etc.

## Roadmap

If you have ideas for releases in the future, it is a good idea to list them in the README.

## Contributing

State if you are open to contributions and what your requirements are for accepting them.

For people who want to make changes to your project, it's helpful to have some documentation on how to get started. Perhaps there is a script that they should run or some environment variables that they need to set. Make these steps explicit. These instructions could also be useful to your future self.

You can also document commands to lint the code or run tests. These steps help to ensure high code quality and reduce the likelihood that the changes inadvertently break something. Having instructions for running tests is especially helpful if it requires external setup, such as starting a Selenium server for testing in a browser.

## Authors and acknowledgment

Show your appreciation to those who have contributed to the project.

## License

For open source projects, say how it is licensed.

## Project status

If you have run out of energy or time for your project, put a note at the top of the README saying that development has slowed down or stopped completely. Someone may choose to fork your project or volunteer to step in as a maintainer or owner, allowing your project to keep going. You can also make an explicit request for maintainer

# Azure Banking Landing Zone with Terraform, AKS and Azure DevOps

[![Terraform landing zone](https://github.com/skmanish519-code/azure-aks-terraform-project/actions/workflows/terraform.yml/badge.svg)](https://github.com/skmanish519-code/azure-aks-terraform-project/actions/workflows/terraform.yml)
[![Docker Build](https://github.com/skmanish519-code/azure-aks-terraform-project/actions/workflows/docker-build.yml/badge.svg)](https://github.com/skmanish519-code/azure-aks-terraform-project/actions/workflows/docker-build.yml)
![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.6-7B42BC?logo=terraform)
![Azure](https://img.shields.io/badge/Azure-Landing%20Zone-0078D4?logo=microsoftazure)
![Kubernetes](https://img.shields.io/badge/AKS-private%20%7C%20HPA%20%7C%20Prometheus-326CE5?logo=kubernetes)

A demo Azure landing zone for a fictional bank, written as reusable Terraform modules (azurerm + azuread) with separate **dev** and **prod** environments. It follows the Azure landing zone pattern: management groups and policy for governance, a hub-and-spoke network with a central firewall, private endpoints for every PaaS service, Entra ID for identity, and a private AKS cluster that runs a containerised .NET 8 API with autoscaling and managed Prometheus/Grafana.

Nothing here refers to a real organisation. Every resource name is built from the workload name (`bank`), the environment and a short suffix you choose, for example `rg-bank-dev-aks-cin`.

## What it demonstrates

| Area | Implementation |
|---|---|
| Governance | Management group hierarchy (platform, landing zones, sandbox, decommissioned), a custom Azure Policy initiative (allowed regions, deny public IPs, required tags), subscription budget alerts |
| Networking | Hub-and-spoke VNets with peering, Azure Firewall + firewall policy, UDRs forcing egress through the firewall, NSGs on every subnet, Azure Bastion, optional VPN Gateway, Private DNS zones linked to every VNet |
| Identity and security | Entra ID admin group (optional PIM-eligible access), user-assigned managed identities, workload identity federation, Key Vault (RBAC, purge protection, private endpoint), Defender for Cloud plans |
| Containers | Private AKS cluster (Entra RBAC, local accounts off, CNI overlay + Cilium, ephemeral OS disks, autoscaling), ACR with `AcrPull` for the kubelet, Key Vault CSI driver, HPA |
| Observability | Log Analytics, workspace-based Application Insights, managed Prometheus with alert rules, optional Managed Grafana, action group, metric and Service Health alerts, diagnostic settings on every service |
| App platform | Linux Web App + Function App with VNet integration and private endpoints, Application Gateway WAF v2 in front |
| Integration | API Management (Developer), Service Bus queue/topic, Event Grid topic delivering to Service Bus, Logic App |
| Data | Azure SQL (Entra-only auth, auditing), Storage and ADLS Gen2 without shared keys, all behind private endpoints, optional VNet-injected Databricks |
| Resilience | Recovery Services vault with an enhanced VM backup policy, resource locks in prod, zone/geo-redundant SKUs in prod |
| CI/CD | GitHub Actions **and** Azure DevOps: fmt, validate, TFLint, Checkov, plan, apply with manual approval, OIDC only (no secrets) |

## Architecture

```mermaid
flowchart TB
    subgraph MG["Management groups + Azure Policy"]
        direction LR
        root["Bank landing zone (env)"] --> platform["Platform<br/>connectivity / identity / management"]
        root --> lz["Landing zones<br/>corp / online"]
        root --> sbx["Sandbox"]
        root --> dec["Decommissioned"]
    end

    internet((Internet)) -->|HTTPS| agw
    onprem((On-premises)) -. VPN .-> vpn

    subgraph HUB["Hub VNet"]
        fw["Azure Firewall<br/>+ policy"]
        bas["Azure Bastion"]
        vpn["VPN Gateway"]
        agw["App Gateway<br/>WAF v2"]
    end

    subgraph APP["App spoke"]
        aks["Private AKS<br/>HPA, workload identity"]
        web["Web App + Function App<br/>VNet integration"]
        vm["Linux jumpbox VM"]
        pe1["Private endpoints<br/>Key Vault, ACR, Web, Service Bus"]
    end

    subgraph DATA["Data spoke"]
        sql[("Azure SQL")]
        adls[("Storage / ADLS Gen2")]
        dbw["Databricks<br/>(VNet injected)"]
    end

    subgraph SHARED["Shared services"]
        kv[("Key Vault")]
        acr[("ACR")]
        apim["API Management"]
        sb["Service Bus / Event Grid / Logic App"]
        mon["Log Analytics, App Insights,<br/>Prometheus, Grafana, alerts"]
        rsv["Recovery Services vault"]
    end

    HUB <-->|peering| APP
    HUB <-->|peering| DATA
    APP -->|0.0.0.0/0 via UDR| fw
    DATA -->|0.0.0.0/0 via UDR| fw
    agw --> web
    bas -->|SSH| vm
    acr -->|AcrPull| aks
    kv -->|CSI driver| aks
    aks --> sql
    web --> sb
    apim --> web
    rsv -. backup .- vm
    aks -. metrics and logs .-> mon
```

| | Hub | App spoke | Data spoke |
|---|---|---|---|
| dev | 10.10.0.0/16 | 10.11.0.0/16 | 10.12.0.0/16 |
| prod | 10.20.0.0/16 | 10.21.0.0/16 | 10.22.0.0/16 |

Every PaaS service has public access turned off and is reached through a private endpoint whose Private DNS zone is linked to the hub and both spokes. When the firewall is enabled, spoke subnets get a route table that sends `0.0.0.0/0` to it and AKS switches to `userDefinedRouting` for egress.

## Repository layout

```
.
├── terraform/
│   ├── modules/                 # 12 reusable modules (table below)
│   ├── landing-zone/            # composition: resource groups, address plan, module wiring
│   ├── environments/
│   │   ├── dev/                 # small SKUs, Audit-mode policy
│   │   └── prod/                # zone/geo redundancy, Deny-mode policy, resource locks
│   ├── .tflint.hcl
│   └── .checkov.yaml            # every skipped check is explained
├── pipelines/azure-devops/      # Azure DevOps YAML (Terraform + app build/deploy)
├── .github/workflows/           # GitHub Actions (Terraform, destroy, Docker build)
├── scripts/                     # one-time state backend and OIDC setup
├── docker/                      # .NET 8 minimal API + multi-stage Dockerfile
└── kubernetes/
    ├── base/                    # Deployment, Service, ConfigMap, HPA, ServiceAccount
    └── overlays/aks/            # ACR image, workload identity, Key Vault secret
```

## Modules

| Module | Resources |
|---|---|
| `governance` | Management groups, custom policy definitions + initiative, policy assignment, subscription budget with alerts |
| `hub-network` | Hub VNet, subnets, NSGs, Azure Firewall + policy and rule collections, Bastion, VPN Gateway (each optional) |
| `spoke-network` | Spoke VNets, subnets, NSGs, route tables via the firewall, hub peering, Private DNS zones + VNet links |
| `security` | Entra admin group, optional PIM eligibility, managed identities, Key Vault (RBAC) + private endpoint, Defender for Cloud plans and contact |
| `aks` | Private AKS cluster, optional user pool, ACR + `AcrPull`, Key Vault CSI, workload identity, managed Prometheus (DCE/DCR), Prometheus alert rules, optional Managed Grafana |
| `app-service` | App Service plan, Linux Web App (VNet integration, private endpoint, health check), Function App with identity-based storage |
| `vm` | Linux VM with no public IP, Entra SSH login, Trusted Launch, reached through Bastion |
| `app-gateway` | WAF policy (OWASP 3.2 + bot rules), Application Gateway WAF v2 with autoscaling |
| `integration` | API Management (Developer), Service Bus namespace/queue/topic, Event Grid topic + subscription, Logic App |
| `data` | Azure SQL server + database with auditing, Storage, ADLS Gen2, private endpoints, optional Databricks |
| `monitoring` | Log Analytics, Application Insights, action group, metric alerts, Service Health alert, diagnostic settings |
| `backup` | Recovery Services vault, enhanced VM backup policy, VM protection |

## Cost control: `enable_*` flags

The expensive services are off by default in both environments. Turn them on for a demo, then off again.

| Flag | Adds | Rough cost (USD/month, list price) |
|---|---|---|
| `enable_firewall` | Azure Firewall Standard and forced routing of spoke egress | ~910 |
| `enable_bastion` | Azure Bastion (Basic in dev, Standard in prod) | ~140 / ~210 |
| `enable_app_gateway` | Application Gateway WAF v2 | ~340 |
| `enable_apim` | API Management Developer | ~50 |
| `enable_vpn_gateway` | VPN Gateway VpnGw1AZ | ~265 |
| `enable_databricks` | Databricks Premium workspace (billed per cluster use) | ~0 idle |
| `enable_managed_grafana` | Azure Managed Grafana Standard | ~50 |
| `enable_pim` | PIM-eligible Contributor for the admin group (needs Entra ID P2) | licence |

A dev deployment with every flag off costs roughly **$250 to $300 a month** (one AKS node, private endpoints, ACR Standard, the jumpbox VM, logs). With every flag on it is roughly **$2,000 a month**. These are estimates; check the [Azure pricing calculator](https://azure.microsoft.com/pricing/calculator/) for your region.

## One-time setup

You need the Azure CLI, Terraform 1.6+, an Azure subscription where you are Owner, and rights to create app registrations in Entra ID.

### 1. Remote state with locking

```bash
az login
LOCATION=centralindia ./scripts/bootstrap-state.sh
```

This creates a storage account with shared keys off, versioning and soft delete. The `azurerm` backend locks state with a blob lease and signs in with Entra ID (`use_azuread_auth = true`).

### 2. OIDC for the pipelines (no secrets)

```bash
GITHUB_REPO=<owner>/<repo> \
TFSTATE_RESOURCE_GROUP=<from step 1> TFSTATE_STORAGE_ACCOUNT=<from step 1> \
./scripts/setup-oidc.sh
az ad app permission admin-consent --id <appId printed above>
```

The script creates one app registration with federated credentials for GitHub (`pull_request`, `main`, and the environments `dev` and `prod`). It gives it Owner on the subscription, Management Group Contributor and Resource Policy Contributor at the tenant root group, Storage Blob Data Contributor on the state account, and the Graph `Group.Create` permission, then prints the values to set next.

**GitHub**
1. Settings > Secrets and variables > Actions > **Variables** (these are IDs, not secrets): `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`, `TFSTATE_RESOURCE_GROUP`, `TFSTATE_STORAGE_ACCOUNT`, `TFSTATE_CONTAINER`, `TF_UNIQUE_SUFFIX`, `JUMPBOX_SSH_PUBLIC_KEY`, and optionally `ADMIN_GROUP_MEMBER_OBJECT_IDS` as a JSON list.
2. Settings > Environments: create `dev` and `prod` and add **required reviewers**. That is the manual approval before apply.

Until `AZURE_CLIENT_ID` is set, the workflow runs only the quality gates.

**Azure DevOps**
1. Project settings > Service connections > Azure Resource Manager > **Workload identity federation (manual)**: create `sc-landing-zone-dev` and `sc-landing-zone-prod`. Copy each Issuer and Subject identifier into `ADO_ISSUER`, `ADO_SUBJECT_DEV` and `ADO_SUBJECT_PROD`, run `setup-oidc.sh` again, then finish each connection with the app's client ID and tenant ID.
2. Pipelines > Library: variable groups `landing-zone-dev` and `landing-zone-prod` with `TFSTATE_RESOURCE_GROUP`, `TFSTATE_STORAGE_ACCOUNT`, `TFSTATE_CONTAINER`, `TF_UNIQUE_SUFFIX` and `JUMPBOX_SSH_PUBLIC_KEY`. The app pipeline also reads `ACR_NAME`, `AKS_RESOURCE_GROUP`, `AKS_CLUSTER_NAME`, `KEY_VAULT_NAME` and `WORKLOAD_CLIENT_ID` from there (values come from `terraform output`).
3. Pipelines > Environments: create `landing-zone-dev`, `landing-zone-prod`, `aks-dev` and `aks-prod`, and add an **Approvals** check.
4. Create pipelines from `pipelines/azure-devops/terraform-landing-zone.yml` and `pipelines/azure-devops/app-build-deploy.yml`.

To let a pipeline deploy to the Entra RBAC cluster, add its service principal object ID to `ADMIN_GROUP_MEMBER_OBJECT_IDS`.

## Deploy

**From a pipeline:** merge to `main`. The pipeline runs fmt, validate, TFLint and Checkov, plans dev and prod, then waits for approval before each apply (dev first, then prod).

On pull requests, each plan also gets an AI review from [azure-devops-ai-agents](https://github.com/skmanish519-code/azure-devops-ai-agents): security findings, a monthly cost estimate and a short summary, posted as one comment per environment. It only reads the plan. Add an `ANTHROPIC_API_KEY` repository secret for the Claude-written summary; without it the rule-based checks still run.

**From your machine:**

```bash
cd terraform/environments/dev
cp backend.hcl.example backend.hcl            # fill in the state account
cp terraform.tfvars.example terraform.tfvars  # suffix, SSH key, alert email, enable_* flags
terraform init -backend-config=backend.hcl
terraform plan -out=tfplan
terraform apply tfplan
```

`backend.hcl`, `*.tfvars`, plan files and state are all git-ignored.

### Run the app on AKS

The cluster is private, so `kubectl` runs inside Azure through `az aks command invoke`. The Azure DevOps app pipeline does the same thing.

```bash
ACR=$(terraform output -raw acr_login_server)
az acr build -r "${ACR%%.*}" -t devops-aks-dotnet-app:v1 ../../../docker

# Store the DB password in Key Vault once. The vault is private, so run this
# from the jumpbox (Bastion) or another machine inside the network.
az keyvault secret set --vault-name "$(terraform output -raw key_vault_name)" --name db-password --value '<value>'

kubectl kustomize ../../../kubernetes/overlays/aks \
  | sed -e "s#__ACR_LOGIN_SERVER__#$ACR#" -e "s#__IMAGE_TAG__#v1#" \
        -e "s#__WORKLOAD_CLIENT_ID__#$(terraform output -raw workload_identity_client_id)#" \
        -e "s#__KEY_VAULT_NAME__#$(terraform output -raw key_vault_name)#" \
        -e "s#__TENANT_ID__#$(az account show --query tenantId -o tsv)#" > app.yaml

az aks command invoke -g "$(terraform output -json resource_group_names | jq -r .aks)" \
  -n "$(terraform output -raw aks_cluster_name)" --file app.yaml \
  --command "kubectl apply -f app.yaml && kubectl get pods,hpa"
```

To run the same app on a local cluster (kind or minikube), create the secret by hand and apply the base:

```bash
kubectl create secret generic devops-secret --from-literal=DB_PASSWORD='<value>'
kubectl apply -k kubernetes/base
```

## Destroy

```bash
cd terraform/environments/dev
terraform destroy
```

Or run the **Terraform destroy** workflow in GitHub Actions. It asks you to type the environment name and waits for that environment's approvers. In prod, remove the resource locks first (set `enable_resource_locks = false` in `environments/prod/main.tf`, apply, then destroy). Key Vault has purge protection, so its name stays reserved for the soft-delete period; use a new `unique_suffix` if you redeploy sooner. Management groups are removed only once no subscription sits under them.

## Autoscaling demo

The HPA targets 50% CPU with 1 to 3 replicas, and the AKS node pools autoscale underneath it. Scaling was tested live by generating load and watching `kubectl get hpa -w`:

<img width="862" height="107" alt="HPA scaling under load" src="https://github.com/user-attachments/assets/f28da1db-c137-41f0-9325-a8b4ed61f0d8" />

## Monitoring

Managed Prometheus scrapes the cluster through a data collection rule, with alert rules for crash-looping pods and an HPA stuck at its maximum. Grafana shows app CPU %, memory (MB) and pod restarts; set `enable_managed_grafana = true` to get Azure Managed Grafana connected to the Prometheus workspace. Container Insights, App Insights and the diagnostic settings of every service land in one Log Analytics workspace, and alerts go to an action group.

<img width="1911" height="907" alt="Grafana dashboard" src="https://github.com/user-attachments/assets/25b5aca1-251b-41fe-84d6-869526d0fdba" />

## Security notes

- No secrets in Git or CI: pipelines sign in with OIDC, Terraform state uses Entra auth, and the app reads its DB password from Key Vault through workload identity.
- Public network access is off for Key Vault, SQL, Storage, the Web App and the Function App, and for ACR and Service Bus on Premium (prod); each has a private endpoint.
- Policy denies public IPs outside the hub and requires tags in prod; dev runs the same rules in Audit mode.
- Containers run as non-root with a read-only root filesystem and all capabilities dropped, and Trivy scans the image.
- Checkov is a blocking gate. Skipped checks are listed with a reason in `terraform/.checkov.yaml`.

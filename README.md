# Azure AKS Platform with Terraform, Docker and GitHub Actions

[![Terraform CI](https://github.com/skmanish519-code/azure-aks-terraform-project/actions/workflows/terraform-ci.yml/badge.svg)](https://github.com/skmanish519-code/azure-aks-terraform-project/actions/workflows/terraform-ci.yml)
[![Docker Build](https://github.com/skmanish519-code/azure-aks-terraform-project/actions/workflows/docker-build.yml/badge.svg)](https://github.com/skmanish519-code/azure-aks-terraform-project/actions/workflows/docker-build.yml)
![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.6-7B42BC?logo=terraform)
![Azure](https://img.shields.io/badge/Azure-AKS%20%7C%20ACR%20%7C%20Key%20Vault-0078D4?logo=microsoftazure)
![Kubernetes](https://img.shields.io/badge/Kubernetes-HPA%20%7C%20probes-326CE5?logo=kubernetes)

An end-to-end, production-style Azure platform: Terraform provisions a private-networked AKS cluster with ACR, Key Vault and Log Analytics; GitHub Actions builds, scans and publishes a containerised .NET 8 API; Kubernetes manifests run it with health probes, autoscaling and hardened pod security.

## What this project demonstrates

| Area | Implementation |
|---|---|
| Infrastructure as Code | Terraform: VNet, subnet + NSG, AKS (Azure CNI, network policy, cluster autoscaler), ACR, Key Vault (RBAC mode), Log Analytics |
| Remote state | `azurerm` backend with partial configuration (`backend.example.hcl`), Azure AD auth to the state account |
| Identity & access | System-assigned managed identity, `AcrPull` for the kubelet, `Key Vault Secrets User` for the CSI driver, OIDC issuer + workload identity enabled |
| CI quality gates | `terraform fmt`, `validate`, TFLint (azurerm ruleset), Checkov IaC scan |
| DevSecOps | Trivy image scan, non-root container, read-only root filesystem, dropped Linux capabilities, no secrets in Git |
| Containers | Multi-stage .NET 8 Dockerfile with cached restore layer |
| Kubernetes | Deployment with readiness/liveness probes, resource requests/limits, ConfigMap, Secret, Service, HPA (CPU 50%, 1 to 3 replicas) |
| Observability | Container Insights to Log Analytics; Prometheus + Grafana dashboards (screenshot below) |

## Architecture

```mermaid
flowchart LR
    dev[Developer] -->|git push / PR| gh[GitHub]
    subgraph CI[GitHub Actions]
        tf[Terraform CI<br/>fmt, validate, TFLint, Checkov]
        img[Docker build<br/>Trivy scan, push]
    end
    gh --> tf
    gh --> img
    img --> reg[(Container registry)]

    subgraph Azure[Azure subscription]
        subgraph RG[Resource group]
            subgraph VNET[VNet 10.0.0.0/16]
                subgraph SNET[AKS subnet + NSG]
                    aks[AKS cluster<br/>autoscaling node pool]
                end
            end
            acr[(ACR)]
            kv[(Key Vault)]
            law[(Log Analytics)]
        end
    end

    tf -. terraform apply .-> RG
    acr -->|AcrPull| aks
    kv -->|Secrets Store CSI| aks
    aks -->|Container Insights| law
    reg --> aks
```

## Repository structure

```
.
├── terraform/                  # Azure infrastructure
│   ├── main.tf                 # VNet, NSG, AKS, ACR, Key Vault, Log Analytics, role assignments
│   ├── variables.tf            # Typed, documented, validated inputs
│   ├── outputs.tf
│   ├── providers.tf            # Provider + remote state backend
│   ├── backend.example.hcl     # Template for remote state settings
│   ├── terraform.tfvars.example
│   └── .tflint.hcl
├── docker/                     # .NET 8 minimal API + multi-stage Dockerfile
├── kubernetes/                 # Deployment, Service, ConfigMap, Secret template, HPA
└── .github/workflows/
    ├── terraform-ci.yml        # IaC quality and security gates
    └── docker-build.yml        # Build, scan and publish the image
```

## Getting started

### Prerequisites
Azure CLI, Terraform 1.6+, Docker, kubectl.

### 1. Provision the infrastructure

```bash
az login
cd terraform
cp terraform.tfvars.example terraform.tfvars        # set unique ACR / Key Vault names
cp backend.example.hcl backend.hcl                   # point at your state storage account
terraform init -backend-config=backend.hcl           # or: terraform init -backend=false
terraform plan -out=tfplan
terraform apply tfplan
```

### 2. Build and push the image to ACR

```bash
ACR=$(terraform -chdir=terraform output -raw acr_login_server)
az acr login --name "${ACR%%.*}"
docker build -t "$ACR/devops-aks-dotnet-app:latest" ./docker
docker push "$ACR/devops-aks-dotnet-app:latest"
```

### 3. Deploy to AKS

```bash
$(terraform -chdir=terraform output -raw get_credentials_command)

kubectl create secret generic devops-secret --from-literal=DB_PASSWORD='<your-password>'
# update the image in kubernetes/deployment.yaml to your ACR login server, then:
kubectl apply -f kubernetes/configmap.yaml
kubectl apply -f kubernetes/deployment.yaml
kubectl apply -f kubernetes/service.yaml
kubectl apply -f kubernetes/hpa.yaml

kubectl get pods,svc,hpa
```

To run it on a local cluster (kind / minikube) instead, build the image locally, load it into the cluster, and set the image name in `deployment.yaml` to the local tag.

### Clean up

```bash
terraform -chdir=terraform destroy
```

## Autoscaling demo

The HPA targets 50% CPU with 1 to 3 replicas. Scaling was tested live by generating load and watching `kubectl get hpa -w`:

<img width="862" height="107" alt="HPA scaling under load" src="https://github.com/user-attachments/assets/f28da1db-c137-41f0-9325-a8b4ed61f0d8" />

## Monitoring

Prometheus scrapes pod CPU, memory and Kubernetes resource metrics; Grafana shows app CPU %, memory (MB) and pod restarts. On AKS, Container Insights also sends logs and metrics to the Log Analytics workspace created by Terraform.

<img width="1911" height="907" alt="Grafana dashboard" src="https://github.com/user-attachments/assets/25b5aca1-251b-41fe-84d6-869526d0fdba" />

## Security notes

- No credentials are stored in the repository. The Kubernetes secret is created at deploy time; `kubernetes/secret.example.yaml` is only a template.
- ACR admin user is disabled; AKS pulls images with its managed identity.
- Key Vault uses Azure RBAC, and the Secrets Store CSI Driver add-on is enabled so pods can mount secrets from it.
- Containers run as non-root with a read-only root filesystem and all capabilities dropped.
- Checkov and Trivy run in CI in report mode; switch them to blocking mode for production use.

## Roadmap

- Continuous deployment to AKS from GitHub Actions using OIDC federation (no stored secrets)
- Helm chart packaging
- Split Terraform into reusable modules (network, aks, registry) with dev/prod environments
- Ingress controller with TLS

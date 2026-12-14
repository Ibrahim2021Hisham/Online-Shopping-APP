<div align="center">

# Online Boutique · GitOps Platform on Kubernetes

**A production-style microservices platform, built step by step and run locally on `kind`.**
GitOps with ArgoCD · CI with GitHub Actions · Autoscaling with HPA · Monitoring with Prometheus, Grafana and Alertmanager

[![validate-manifests](https://github.com/Ibrahim2021Hisham/Online-Shopping-APP/actions/workflows/validate-manifests.yaml/badge.svg)](https://github.com/Ibrahim2021Hisham/Online-Shopping-APP/actions/workflows/validate-manifests.yaml)

![Kubernetes](https://img.shields.io/badge/Kubernetes-kind%20v1.31-326CE5?style=for-the-badge&logo=kubernetes&logoColor=white)
![Docker](https://img.shields.io/badge/Docker%20Desktop-WSL2-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![ArgoCD](https://img.shields.io/badge/ArgoCD-GitOps-EF7B4D?style=for-the-badge&logo=argo&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-CI-2088FF?style=for-the-badge&logo=githubactions&logoColor=white)
![Helm](https://img.shields.io/badge/Helm-charts-0F1689?style=for-the-badge&logo=helm&logoColor=white)
![Kustomize](https://img.shields.io/badge/Kustomize-overlays-326CE5?style=for-the-badge&logo=kubernetes&logoColor=white)
![Prometheus](https://img.shields.io/badge/Prometheus-metrics-E6522C?style=for-the-badge&logo=prometheus&logoColor=white)
![Grafana](https://img.shields.io/badge/Grafana-dashboards-F46800?style=for-the-badge&logo=grafana&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-ready%20(AWS)-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)

<br/>

<img src="docs/images/architecture.gif" alt="Animated architecture of the platform: Git push, CI, ArgoCD sync, 11 pods, monitoring and the blocked AWS path" width="100%"/>

<sub>Animated architecture. Dots show real flows: <b>git push</b>, <b>GitOps sync</b>, <b>HTTP requests</b>, <b>gRPC calls</b> and <b>metrics</b>. Static version: <a href="docs/images/architecture.png">architecture.png</a> · <a href="docs/images/architecture.svg">architecture.svg</a></sub>

</div>

---

## Table of contents

| | Section | What you will find |
|---|---|---|
| 1 | [Overview](#overview) | What this project is, and what is original vs reused |
| 2 | [Why not AWS, and what we did instead](#why-not-aws-and-what-we-did-instead) | The `OptInRequired` blocker and the local solution |
| 3 | [Architecture](#architecture) | Layers, request flow, GitOps flow |
| 4 | [Tech stack](#tech-stack) | Every tool and why it is here |
| 5 | [The 11 pods](#the-11-pods) | Each pod, its language, port and role, plus how pods are created |
| 6 | [Repository structure](#repository-structure) | Where everything lives |
| 7 | [Build log: step by step](#build-log-step-by-step) | Every phase we executed, with commands |
| 8 | [CI and CD explained](#ci-and-cd-explained) | GitHub Actions + ArgoCD |
| 9 | [Autoscaling (HPA)](#autoscaling-hpa) | How the frontend scales |
| 10 | [Monitoring and alerting](#monitoring-and-alerting) | Prometheus, Grafana, Alertmanager |
| 11 | [Troubleshooting log](#troubleshooting-log) | Real problems and how each was fixed |
| 12 | [Resource budget](#resource-budget) | Running 20+ pods on 7.9 GB of RAM |
| 13 | [Quick start](#quick-start) | Reproduce it on your own machine |
| 14 | [Roadmap](#roadmap) | What is done and what comes next |
| 15 | [Credits and license](#credits-and-license) | Upstream project and attribution |

### Project status at a glance

| Area | Status | Notes |
|---|---|---|
| Local Kubernetes cluster (kind) | 🟢 Running | Cluster `boutique`, one control-plane node, Kubernetes v1.31.0 |
| Online Boutique (11 pods) | 🟢 Running | Deployed from a Kustomize overlay, managed by ArgoCD |
| GitOps / CD (ArgoCD) | 🟢 Synced and Healthy | Automated sync, prune and selfHeal |
| CI (GitHub Actions) | 🟢 Configured | `validate-manifests`: kustomize build + kubeconform |
| Autoscaling (HPA) | 🟢 Deployed | Frontend, 1 to 3 replicas at 70% CPU |
| Monitoring (Prometheus + Grafana) | 🟢 Running | Lightweight charts, no operator |
| Alerting (Alertmanager) | 🟢 Running | Rule `PodRestartingTooMuch` loaded |
| AWS infrastructure (Terraform) | 🟡 Ready, not applied | `init` OK; `plan` lists 37 resources but hits `OptInRequired`, so `apply` is blocked by account activation |
| Centralised logging (ELK) | 🔴 Skipped | Too heavy for a 7.9 GB machine |

---

## Overview

**Online Boutique** is a small e-commerce store (browse products, add to cart, check out) built as **11 cooperating pods** that talk to each other over **gRPC**. It is a classic demonstration of a **microservices architecture**: instead of one big application, many small services each own one business function and scale independently.

> [!NOTE]
> **What is original in this repository, and what is reused**
> - **Reused (not written by me):** the 11 application services come from Google's open source [Online Boutique](https://github.com/GoogleCloudPlatform/microservices-demo) demo (Apache 2.0), pinned at **v0.10.2**.
> - **Original work in this repo:** the platform around the app. That means the Kustomize overlay and patches, the ArgoCD Application and GitOps wiring, the HPA, the CI workflow, the monitoring and alerting configuration, the Terraform code for AWS, and this documentation.

**The goal of the project is the platform, not the shop.** It shows how to take a microservices application and run it the way a real team would: everything declared in Git, deployed automatically, validated by CI, observed with metrics and alerts, and able to scale under load.

### What the platform does

| Capability | How it is delivered |
|---|---|
| Everything as code | Kubernetes manifests, Helm values and Terraform live in Git |
| Continuous delivery | ArgoCD pulls Git into the cluster and keeps it in sync |
| Continuous integration | GitHub Actions validates every change before it matters |
| Self-healing | If someone edits the cluster by hand, ArgoCD reverts it to Git |
| Autoscaling | HPA adds frontend pods when CPU rises |
| Observability | Prometheus collects, Grafana shows, Alertmanager notifies |

---

## Why not AWS, and what we did instead

The project was **designed for AWS**: Terraform builds a VPC and an EKS cluster, an Application Load Balancer exposes the app through the Kubernetes Gateway API, and Route 53 with ExternalDNS provides the domain. All of that Terraform exists in this repo (`terraform/`) and was taken as far as it could go without an activated account.

### What happened

```text
terraform init    ->  OK       (providers and modules downloaded)
terraform plan    ->  lists 37 resources to add, but the run reports:
                      Error: OptInRequired: You are not subscribed to this service.
terraform apply   ->  not possible until the account is activated
```

The AWS account could not use EC2 yet. AWS requires a **valid payment method** (a Visa or Mastercard, including virtual cards) before it activates the compute services that EKS depends on. Without a card, there is no way to continue on AWS: this is an account-level requirement, not something Terraform, a different region or a different IAM policy can fix.

```mermaid
flowchart LR
    A(["terraform init"]):::ok --> B(["terraform plan<br/>37 resources to add"]):::ok --> D["EC2 API calls"]:::bad
    D --> E["OptInRequired<br/>not subscribed to this service"]:::bad
    E --> F{"Payment method<br/>available?"}
    F -- "no (today)" --> G(["Run the same platform<br/>on kind, locally"]):::good
    F -- "later" --> H(["Resume terraform apply<br/>on AWS"]):::plan
    classDef ok fill:#0e4429,stroke:#3fb950,color:#e6edf3
    classDef bad fill:#5c1d1d,stroke:#f85149,color:#e6edf3
    classDef good fill:#0c2d6b,stroke:#58a6ff,color:#e6edf3
    classDef plan fill:#3d2e00,stroke:#d29922,color:#e6edf3
```

### The solution: the same platform on `kind`

[kind](https://kind.sigs.k8s.io/) (Kubernetes in Docker) runs a real, conformant Kubernetes cluster inside a Docker container on the developer's laptop. It needs no account, no card and no cloud bill, and it is driven with the very same `kubectl` and `helm` commands as EKS. Everything that makes this project valuable (GitOps, CI, probes, HPA, monitoring, alerting) works identically. Only the cloud-specific plumbing is swapped.

| Concern | Planned on AWS | What runs locally instead |
|---|---|---|
| Cluster | Terraform builds a VPC and **EKS** | `kind create cluster` (one command) |
| Admin access | Bastion host over SSH | `kubectl` straight from the laptop |
| Public entry | ALB via **Gateway API** + AWS Load Balancer Controller | `kubectl port-forward` to `localhost` |
| DNS and TLS | Route 53, ExternalDNS, ACM certificate | Not needed (`localhost:8080`) |
| Storage | EBS CSI driver | Pods without persistent volumes (data is demo data) |
| Logging | ELK on EKS | Skipped (too heavy for 7.9 GB), see [Roadmap](#roadmap) |
| Cost | EKS control plane and NAT Gateway are billed hourly | **0** |

> [!IMPORTANT]
> Nothing from the AWS plan is thrown away. The Terraform code stays in `terraform/` and is ready to apply the day a payment method is available. See [Roadmap](#roadmap).

<details>
<summary><b>What the planned AWS architecture looks like (click to expand)</b></summary>

```mermaid
flowchart TB
    dev["Developer<br/>Terraform + kubectl"]:::blue
    subgraph AWS["AWS account"]
        r53["Route 53<br/>*.yourdomain.com"]:::orange
        subgraph VPC["VPC (Terraform module)"]
            alb["Application Load Balancer<br/>Gateway API + HTTPRoute"]:::orange
            subgraph PUB["Public subnets"]
                bastion["Bastion host"]:::dim
                nat["NAT Gateway"]:::dim
            end
            subgraph PRIV["Private subnets"]
                eks["EKS cluster<br/>managed node group"]:::blue
                argocd["ArgoCD"]:::orange
                app["Online Boutique<br/>11 pods"]:::green
                dns["ExternalDNS"]:::purple
            end
        end
    end
    gh["GitHub<br/>repo + Actions"]:::white
    dev -- "terraform apply" --> VPC
    dev -- "ssh" --> bastion
    bastion -- "kubectl / helm" --> eks
    gh -- "pull" --> argocd
    argocd -- "sync" --> app
    dns -- "creates records" --> r53
    r53 --> alb --> app
    nat -. "egress" .-> eks
    classDef blue fill:#0c2d6b,stroke:#58a6ff,color:#e6edf3
    classDef green fill:#0e4429,stroke:#3fb950,color:#e6edf3
    classDef orange fill:#4a2a0a,stroke:#f0883e,color:#e6edf3
    classDef purple fill:#2e1f5e,stroke:#bc8cff,color:#e6edf3
    classDef white fill:#21262d,stroke:#8b949e,color:#e6edf3
    classDef dim fill:#161b22,stroke:#8b949e,color:#8b949e
```

</details>

---

## Architecture

The animated diagram at the top of this page shows the whole system. The sections below break it into layers and flows.

### Layers

```mermaid
flowchart TB
    dev["Developer<br/>VS Code + Git"]:::blue
    subgraph GH["GitHub"]
        repo[("Repository<br/>k8s/ · argocd/ · observability/")]:::white
        ci["GitHub Actions<br/>validate-manifests"]:::yellow
    end
    subgraph DOCKER["Docker Desktop (WSL2 backend)"]
        subgraph KIND["kind cluster: boutique"]
            subgraph NSARGO["namespace: argocd"]
                argo["ArgoCD<br/>server · repo-server · controller"]:::orange
            end
            subgraph NSAPP["namespace: boutique"]
                fe["frontend"]:::cyan
                svc["9 microservices"]:::green
                redis[("redis-cart")]:::red
                hpa(["HPA 1 to 3"]):::purple
            end
            subgraph NSMON["namespace: monitoring"]
                ksm["kube-state-metrics"]:::purple
                prom["Prometheus"]:::purple
                am["Alertmanager"]:::pink
                gf["Grafana"]:::orange
            end
            ms["metrics-server<br/>(kube-system)"]:::purple
        end
    end
    user["Browser"]:::cyan

    dev -- "git push" --> repo
    repo -- "on push / PR" --> ci
    argo -- "pull" --> repo
    argo -- "sync, prune, selfHeal" --> NSAPP
    user -- "port-forward :8080" --> fe
    fe -- "gRPC" --> svc
    svc --> redis
    ms -- "CPU metrics" --> hpa
    hpa -- "scale" --> fe
    ksm --> prom
    prom -- "scrape" --> NSAPP
    prom -- "alerts" --> am
    prom -- "query" --> gf
    user -- "port-forward :3000" --> gf

    classDef blue fill:#0c2d6b,stroke:#58a6ff,color:#e6edf3
    classDef green fill:#0e4429,stroke:#3fb950,color:#e6edf3
    classDef orange fill:#4a2a0a,stroke:#f0883e,color:#e6edf3
    classDef purple fill:#2e1f5e,stroke:#bc8cff,color:#e6edf3
    classDef cyan fill:#0b3a40,stroke:#39c5cf,color:#e6edf3
    classDef red fill:#5c1d1d,stroke:#f85149,color:#e6edf3
    classDef pink fill:#5a1f3d,stroke:#f778ba,color:#e6edf3
    classDef yellow fill:#3d2e00,stroke:#d29922,color:#e6edf3
    classDef white fill:#21262d,stroke:#8b949e,color:#e6edf3
```

### The GitOps delivery flow

The cluster is never changed by hand. A change travels from a commit to a running pod like this:

```mermaid
sequenceDiagram
    autonumber
    actor Dev as Developer
    participant GH as GitHub repo
    participant CI as GitHub Actions
    participant Argo as ArgoCD
    participant API as kube-apiserver
    participant K as kubelet
    Dev->>GH: git push (k8s/overlays/kind)
    GH-->>CI: trigger validate-manifests
    CI->>CI: kustomize build, then kubeconform
    CI-->>GH: success or failure status
    Argo->>GH: refresh (repo-server renders the overlay)
    Argo->>API: diff desired vs live state, then apply
    API->>K: Deployment creates ReplicaSet creates Pods
    K-->>API: readiness probes pass, pod is Ready
    Argo-->>Dev: Application is Synced and Healthy
```

### What happens when someone opens the store

A single page view fans out into several gRPC calls. A checkout touches almost every service.

```mermaid
sequenceDiagram
    actor U as Browser
    participant F as frontend
    participant P as productcatalog
    participant Cu as currency
    participant R as recommendation
    participant A as adservice
    participant Ca as cartservice
    participant Re as redis-cart
    participant Co as checkout
    participant Pay as payment
    participant S as shipping
    participant E as email
    U->>F: GET / (through port-forward :8080)
    par Data for the home page
        F->>P: ListProducts
        F->>Cu: Convert prices
        F->>R: ListRecommendations
        F->>A: GetAds
        F->>Ca: GetCart
    end
    Ca->>Re: read cart items
    Re-->>Ca: items
    F-->>U: rendered HTML
    U->>F: POST /cart/checkout
    F->>Co: PlaceOrder
    Co->>Ca: GetCart
    Co->>P: GetProduct
    Co->>Cu: Convert
    Co->>S: GetQuote / ShipOrder (mock)
    Co->>Pay: Charge (mock)
    Co->>E: SendOrderConfirmation (mock)
    Co-->>F: order result
    F-->>U: confirmation page
```

---

## Tech stack

| Layer | Tool | Why it is here |
|---|---|---|
| Local machine | ![Windows](https://img.shields.io/badge/Windows%2010-0078D6?logo=windows&logoColor=white) ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE?logo=powershell&logoColor=white) ![VS Code](https://img.shields.io/badge/VS%20Code-007ACC?logo=visualstudiocode&logoColor=white) | Development environment (7.9 GB RAM) |
| Containers | ![Docker](https://img.shields.io/badge/Docker%20Desktop-2496ED?logo=docker&logoColor=white) ![WSL2](https://img.shields.io/badge/WSL2-FCC624?logo=linux&logoColor=black) | Container runtime; WSL2 backend uses far less fixed memory than Hyper-V |
| Cluster | ![kind](https://img.shields.io/badge/kind-326CE5?logo=kubernetes&logoColor=white) ![kubectl](https://img.shields.io/badge/kubectl-326CE5?logo=kubernetes&logoColor=white) | A real Kubernetes cluster that runs inside Docker |
| Packaging | ![Kustomize](https://img.shields.io/badge/Kustomize-326CE5?logo=kubernetes&logoColor=white) ![Helm](https://img.shields.io/badge/Helm-0F1689?logo=helm&logoColor=white) | Kustomize for the app overlay and patches; Helm for ArgoCD, metrics-server, Prometheus and Grafana |
| CD | ![ArgoCD](https://img.shields.io/badge/ArgoCD-EF7B4D?logo=argo&logoColor=white) | Pulls Git into the cluster, prunes, self-heals |
| CI | ![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-2088FF?logo=githubactions&logoColor=white) ![kubeconform](https://img.shields.io/badge/kubeconform-0.6.7-555) | Validates the rendered manifests on every push and PR |
| Scaling | ![HPA](https://img.shields.io/badge/HPA-autoscaling%2Fv2-326CE5?logo=kubernetes&logoColor=white) ![metrics-server](https://img.shields.io/badge/metrics--server-326CE5) | Scales the frontend on CPU |
| Observability | ![Prometheus](https://img.shields.io/badge/Prometheus-E6522C?logo=prometheus&logoColor=white) ![Grafana](https://img.shields.io/badge/Grafana-F46800?logo=grafana&logoColor=white) ![Alertmanager](https://img.shields.io/badge/Alertmanager-E6522C?logo=prometheus&logoColor=white) | Metrics, dashboards, alerts |
| Cloud (planned) | ![Terraform](https://img.shields.io/badge/Terraform-7B42BC?logo=terraform&logoColor=white) ![AWS](https://img.shields.io/badge/AWS-EKS-FF9900?logo=amazonaws&logoColor=white) | VPC, EKS, bastion: ready, waiting on account activation |
| Application | ![Go](https://img.shields.io/badge/Go-00ADD8?logo=go&logoColor=white) ![Python](https://img.shields.io/badge/Python-3776AB?logo=python&logoColor=white) ![Node.js](https://img.shields.io/badge/Node.js-339933?logo=nodedotjs&logoColor=white) ![Java](https://img.shields.io/badge/Java-ED8B00?logo=openjdk&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![Redis](https://img.shields.io/badge/Redis-DC382D?logo=redis&logoColor=white) | Polyglot services from upstream, talking gRPC |

---

## The 11 pods

Everything in the `boutique` namespace. All 11 run as one pod each. Only the cart uses persistence.

| # | Pod | Language | Port | Role | Probe timeout patched |
|---|---|---|---|---|---|
| 1 | `frontend` | Go | 8080 | HTTP server for the website. Needs no login; creates a session id per visitor. **Autoscaled by HPA.** | no |
| 2 | `cartservice` | C# | 7070 | Stores and reads each user's cart in Redis | ✅ |
| 3 | `redis-cart` | Redis | 6379 | The only stateful pod: holds cart items in memory | no |
| 4 | `productcatalogservice` | Go | 3550 | Serves the product list from a JSON file, search and lookup | no |
| 5 | `currencyservice` | Node.js | 7000 | Converts money between currencies (highest QPS service) | ✅ |
| 6 | `paymentservice` | Node.js | 50051 | Mock card charge, returns a transaction id | ✅ |
| 7 | `shippingservice` | Go | 50051 | Mock shipping quote and shipment | no |
| 8 | `emailservice` | Python | 8080 | Mock order confirmation email (just logs) | ✅ |
| 9 | `checkoutservice` | Go | 5050 | Orchestrates cart, payment, shipping and email into an order | no |
| 10 | `recommendationservice` | Python | 8080 | Suggests products based on the cart | ✅ |
| 11 | `adservice` | Java | 9555 | Returns text ads for context words | ✅ |

> [!NOTE]
> Two upstream components are **removed on purpose** by the overlay: `loadgenerator` (it keeps CPU busy, which a laptop cannot afford) and the `frontend-external` LoadBalancer Service (there is no cloud load balancer on kind). Traffic comes in through `kubectl port-forward`.

> [!TIP]
> **Why only the cart is stateful.** The demo is intentionally stateless so it deploys anywhere and keeps the focus on platform concerns (CI/CD, observability, scaling). Orders are not stored, the product catalog is a static JSON loaded into memory, and payment, shipping and email are mocks. If `redis-cart` is deleted, carts are lost.

### How a pod is created, from commit to traffic

```mermaid
flowchart LR
    A["git push<br/>(overlay change)"]:::blue --> B["Kustomize renders<br/>upstream + patches"]:::yellow
    B --> C["ArgoCD diffs<br/>Git vs cluster"]:::orange
    C --> D["Deployment<br/>(desired state)"]:::green
    D --> E["ReplicaSet<br/>(keeps N pods)"]:::green
    E --> F["Pod scheduled<br/>on the kind node"]:::cyan
    F --> G["Image pulled<br/>container started"]:::cyan
    G --> H{"Readiness<br/>probe OK?"}
    H -- yes --> I(["Ready: added to<br/>Service endpoints"]):::good
    H -- no --> J["Held out of traffic"]:::bad
    I --> K{"Liveness<br/>probe OK?"}
    K -- yes --> I
    K -- no --> L["kubelet kills and<br/>restarts the container"]:::bad
    L --> G
    classDef blue fill:#0c2d6b,stroke:#58a6ff,color:#e6edf3
    classDef yellow fill:#3d2e00,stroke:#d29922,color:#e6edf3
    classDef orange fill:#4a2a0a,stroke:#f0883e,color:#e6edf3
    classDef green fill:#0e4429,stroke:#3fb950,color:#e6edf3
    classDef cyan fill:#0b3a40,stroke:#39c5cf,color:#e6edf3
    classDef good fill:#0e4429,stroke:#3fb950,color:#e6edf3,stroke-width:3px
    classDef bad fill:#5c1d1d,stroke:#f85149,color:#e6edf3
```

Pods also exist outside `boutique`, created by the platform tooling:

| Namespace | What runs there | Created by |
|---|---|---|
| `boutique` | The 11 application pods | ArgoCD (from the Kustomize overlay) |
| `argocd` | ArgoCD server, repo-server, application-controller and supporting components | Helm |
| `monitoring` | `prometheus-server`, `prometheus-alertmanager`, `prometheus-kube-state-metrics`, `grafana` | Helm |
| `kube-system` | `metrics-server` (feeds the HPA), plus the cluster's own system pods | Helm / kind |

---

## Repository structure

```text
Online-Shopping-APP/
├── README.md                          <- you are here
├── PROGRESS.md                        <- running notes of what was done
├── docs/
│   └── images/                        <- architecture.gif / .png / .svg
├── k8s/
│   └── overlays/
│       └── kind/                      <- the deployed app (what ArgoCD watches)
│           ├── kustomization.yaml     <- upstream v0.10.2 + patches
│           ├── namespace.yaml
│           ├── hpa.yaml               <- frontend autoscaler
│           └── probes-patch.yaml      <- relaxed probe timeouts (6 services)
├── argocd/
│   └── boutique-app-kind.yaml         <- ArgoCD Application "boutique-kind"
├── observability/
│   └── kind/
│       ├── prometheus-lite-values.yaml  <- Prometheus + Alertmanager + alert rule
│       ├── grafana-lite-values.yaml     <- Grafana + Prometheus datasource
│       └── prometheus-values.yaml       <- first attempt (kube-prometheus-stack), kept for reference
├── .github/
│   └── workflows/
│       └── validate-manifests.yaml    <- CI
└── terraform/                         <- AWS: VPC + EKS + bastion (validated, not applied)
```

---

## Build log: step by step

This is the exact path that was followed, including the detour caused by AWS.

```mermaid
flowchart LR
    subgraph AWSP["Attempt 1: AWS"]
        P0["Phase 0<br/>Tools"]:::a --> P1["Phase 1<br/>AWS identity"]:::a --> P2["Phase 2<br/>Terraform<br/>init + plan"]:::a --> P3{"Phase 3<br/>apply blocked"}:::bad
    end
    subgraph LOC["Attempt 2: local platform"]
        P4["Phase 4<br/>Docker + WSL2"]:::b --> P5["Phase 5<br/>kind cluster"]:::b --> P6["Phase 6<br/>Boutique via<br/>Kustomize"]:::c --> P7["Phase 7<br/>ArgoCD<br/>GitOps"]:::c --> P8["Phase 8<br/>metrics-server<br/>+ HPA"]:::d --> P9["Phase 9<br/>CI"]:::d --> P10["Phase 10<br/>Monitoring"]:::e --> P11["Phase 11<br/>Alerting"]:::e
    end
    P3 --> P4
    classDef a fill:#0c2d6b,stroke:#58a6ff,color:#e6edf3
    classDef bad fill:#5c1d1d,stroke:#f85149,color:#e6edf3
    classDef b fill:#0b3a40,stroke:#39c5cf,color:#e6edf3
    classDef c fill:#4a2a0a,stroke:#f0883e,color:#e6edf3
    classDef d fill:#0e4429,stroke:#3fb950,color:#e6edf3
    classDef e fill:#2e1f5e,stroke:#bc8cff,color:#e6edf3
```

> All commands are **PowerShell on Windows 10**, run from the project root unless stated otherwise.

### Phase 0: Install the tools

```powershell
winget install -e --id Amazon.AWSCLI
winget install -e --id Hashicorp.Terraform --scope user
winget install -e --id Git.Git --scope user
winget install -e --id Docker.DockerDesktop
winget install -e --id Kubernetes.kind --scope user
winget install -e --id Kubernetes.kubectl --scope user
winget install -e --id Helm.Helm --scope user
```

Verify (open a **new** terminal so `PATH` refreshes):

```powershell
aws --version ; terraform -version ; kind version ; kubectl version --client ; helm version
```

### Phase 1: AWS identity (done from the terminal)

The CLI signs in once through the browser, then everything else is scripted. The root user is used **only** to create a dedicated IAM user.

```powershell
aws login --profile bootstrap
aws iam create-user --user-name terraform-admin --profile bootstrap
aws iam attach-user-policy --user-name terraform-admin `
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess --profile bootstrap

# The access key is stored directly into the CLI config, never printed
$key = aws iam create-access-key --user-name terraform-admin --profile bootstrap | ConvertFrom-Json
aws configure set aws_access_key_id     $key.AccessKey.AccessKeyId
aws configure set aws_secret_access_key $key.AccessKey.SecretAccessKey
aws configure set region us-east-1
aws sts get-caller-identity        # Arn must end with user/terraform-admin
```

> [!WARNING]
> `AdministratorAccess` is acceptable for a learning account only. Never commit or share access keys, enable MFA on the root user, and use the root user only for setup.

### Phase 2: Terraform init and plan

```powershell
cd terraform
$ip = (Invoke-RestMethod https://checkip.amazonaws.com).Trim()
"my_ip_cidr = `"$ip/32`"" | Set-Content terraform.tfvars    # SSH to the bastion only from my IP
terraform init
terraform plan
```

Result: `terraform init` succeeded (VPC module 5.21.0, EKS module 20.37.2, AWS provider 5.x) and `terraform plan` listed **37 resources to add**, but also reported the `OptInRequired` error described next. `terraform.tfvars`, `.terraform/`, `*.tfstate` and `*.pem` are git-ignored.

### Phase 3: The AWS blocker

The plan run reported `OptInRequired: You are not subscribed to this service` for the EC2 service. See [Why not AWS](#why-not-aws-and-what-we-did-instead). Decision: continue on `kind` and keep the Terraform for later.

### Phase 4: Docker Desktop on WSL2

Docker Desktop first tried to start on Hyper-V and failed with "not enough memory". The fix was to switch to the **WSL2** backend.

```powershell
dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
# restart Windows, then:
winget install -e --id Microsoft.WSL
wsl --update
wsl --status          # Default Version: 2
docker ps             # an empty table means the engine is up
```

If the engine hangs on start, recreating the Docker distro fixes it: `wsl --shutdown` then `wsl --unregister docker-desktop` and reopen Docker Desktop. More in the [Troubleshooting log](#troubleshooting-log).

### Phase 5: Create the kind cluster

```powershell
kind create cluster --name boutique --image kindest/node:v1.31.0
kubectl get nodes
```

```text
NAME                     STATUS   ROLES           VERSION
boutique-control-plane   Ready    control-plane   v1.31.0
```

### Phase 6: Deploy Online Boutique with a Kustomize overlay

Instead of copying the upstream YAML, the overlay **references** the upstream release and changes only what is needed. This keeps the repo small and makes every customisation explicit.

<details>
<summary><b>k8s/overlays/kind/kustomization.yaml (excerpt)</b></summary>

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: boutique

resources:
  - namespace.yaml
  - hpa.yaml
  - https://raw.githubusercontent.com/GoogleCloudPlatform/microservices-demo/v0.10.2/release/kubernetes-manifests.yaml

patches:
  # No cloud load balancer on kind: drop the external Service
  - patch: |-
      $patch: delete
      apiVersion: v1
      kind: Service
      metadata:
        name: frontend-external
  # Synthetic traffic is too expensive on a laptop: drop the load generator
  - patch: |-
      $patch: delete
      apiVersion: apps/v1
      kind: Deployment
      metadata:
        name: loadgenerator
  # Relaxed probe timeouts for slow nodes (see Troubleshooting log)
  - path: probes-patch.yaml
    target: { kind: Deployment, name: adservice }
  - path: probes-patch.yaml
    target: { kind: Deployment, name: cartservice }
  - path: probes-patch.yaml
    target: { kind: Deployment, name: emailservice }
  - path: probes-patch.yaml
    target: { kind: Deployment, name: recommendationservice }
  - path: probes-patch.yaml
    target: { kind: Deployment, name: currencyservice }
  - path: probes-patch.yaml
    target: { kind: Deployment, name: paymentservice }
```

</details>

Preview what will be deployed before anything touches the cluster:

```powershell
kubectl kustomize k8s\overlays\kind | Select-String -Pattern "timeoutSeconds: 5" | Measure-Object   # Count = 12 (6 services x 2 probes)
```

### Phase 7: GitOps with ArgoCD

Install ArgoCD with Helm, then register **one Application** that points at the overlay. From this moment Git is the source of truth.

```powershell
helm repo add argo https://argoproj.github.io/argo-helm
helm repo update
helm install argocd argo/argo-cd -n argocd --create-namespace
kubectl apply -f argocd\boutique-app-kind.yaml
kubectl get applications -n argocd        # boutique-kind   Synced   Healthy
```

<details>
<summary><b>argocd/boutique-app-kind.yaml (representative)</b></summary>

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: boutique-kind
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/Ibrahim2021Hisham/Online-Shopping-APP.git
    targetRevision: HEAD
    path: k8s/overlays/kind
  destination:
    server: https://kubernetes.default.svc
    namespace: boutique
  syncPolicy:
    automated:
      prune: true       # delete what was removed from Git
      selfHeal: true    # revert manual changes in the cluster
```

</details>

Open the store:

```powershell
kubectl port-forward svc/frontend -n boutique 8080:80     # then browse http://localhost:8080
```

### Phase 8: metrics-server and the HPA

The HPA needs live CPU numbers, so metrics-server comes first. On kind its kubelet certificates are self-signed, hence `--kubelet-insecure-tls`.

```powershell
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm install metrics-server metrics-server/metrics-server -n kube-system `
  --set "args={--kubelet-insecure-tls}"
kubectl top nodes ; kubectl top pods -n boutique
```

The HPA itself ships through Git (`k8s/overlays/kind/hpa.yaml`), not through `kubectl`. Details in [Autoscaling](#autoscaling-hpa).

### Phase 9: CI

A GitHub Actions workflow renders the overlay and validates it. See [CI and CD explained](#ci-and-cd-explained).

### Phase 10: Monitoring (and a change of plan)

The first attempt used `kube-prometheus-stack`. Its operator crashed with a segmentation fault (exit code 139) and the whole stack exhausted the laptop's RAM, taking Docker down with it. It was replaced by the **plain Prometheus and Grafana charts**: no operator, no node-exporter, short retention, no persistent volumes. Details in [Monitoring and alerting](#monitoring-and-alerting).

```powershell
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update
helm install prometheus prometheus-community/prometheus -n monitoring --create-namespace `
  -f observability\kind\prometheus-lite-values.yaml --timeout 20m
helm install grafana grafana/grafana -n monitoring `
  -f observability\kind\grafana-lite-values.yaml --timeout 20m
```

### Phase 11: Alerting

An alert rule for pod restarts was added to the Prometheus values and applied with `helm upgrade`. Alertmanager was switched on with tiny resource limits.

```powershell
helm upgrade prometheus prometheus-community/prometheus -n monitoring `
  -f observability\kind\prometheus-lite-values.yaml --timeout 20m
```

---

## CI and CD explained

CI and CD answer two different questions, and they run in two different places.

| | **CI** (Continuous Integration) | **CD** (Continuous Delivery) |
|---|---|---|
| Question | "Is this change valid?" | "Is the cluster running what Git says?" |
| Tool | GitHub Actions | ArgoCD |
| Runs on | GitHub's servers | Inside the cluster |
| Style | Push: reacts to a commit | Pull: ArgoCD fetches Git and reconciles |
| Result | Pass or fail on the commit | Application `Synced` and `Healthy` |

```mermaid
flowchart LR
    C["Commit<br/>git push"]:::blue --> CI["CI: GitHub Actions<br/>kustomize build<br/>kubeconform"]:::yellow
    C --> G[("Git main<br/>source of truth")]:::white
    CI -- "pass / fail" --> G
    G -- "ArgoCD pulls" --> A["CD: ArgoCD<br/>diff + sync"]:::orange
    A --> K["kind cluster<br/>Deployments, HPA"]:::green
    K -- "drift detected" --> A
    classDef blue fill:#0c2d6b,stroke:#58a6ff,color:#e6edf3
    classDef yellow fill:#3d2e00,stroke:#d29922,color:#e6edf3
    classDef white fill:#21262d,stroke:#8b949e,color:#e6edf3
    classDef orange fill:#4a2a0a,stroke:#f0883e,color:#e6edf3
    classDef green fill:#0e4429,stroke:#3fb950,color:#e6edf3
```

### CI: `validate-manifests`

On every push or pull request that touches `k8s/`, `argocd/` or `observability/`, GitHub renders the `kind` overlay with `kubectl kustomize` and validates the result with [kubeconform](https://github.com/yannh/kubeconform). A typo in YAML is caught on GitHub before ArgoCD ever sees it. The workflow can also be started by hand with **Run workflow**.

<details>
<summary><b>.github/workflows/validate-manifests.yaml</b></summary>

```yaml
name: validate-manifests

on:
  workflow_dispatch:
  push:
    branches: [main]
    paths:
      - "k8s/**"
      - "argocd/**"
      - "observability/**"
      - ".github/workflows/validate-manifests.yaml"
  pull_request:
    paths:
      - "k8s/**"
      - "argocd/**"
      - "observability/**"

jobs:
  validate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5

      - name: Build kind overlay
        run: kubectl kustomize k8s/overlays/kind > rendered.yaml

      - name: Install kubeconform
        run: |
          curl -sSL https://github.com/yannh/kubeconform/releases/download/v0.6.7/kubeconform-linux-amd64.tar.gz | tar xz
          sudo mv kubeconform /usr/local/bin/

      - name: Validate manifests
        run: kubeconform -strict -ignore-missing-schemas -summary rendered.yaml
```

</details>

### CD: ArgoCD

ArgoCD runs inside the cluster and compares the overlay in Git with what is live. With `automated`, `prune` and `selfHeal` enabled:

- a commit to `k8s/overlays/kind` is applied automatically (no `kubectl apply`);
- anything deleted from Git is deleted from the cluster;
- a manual `kubectl edit` is **reverted**, which is why every change in this project goes through Git.

Open the ArgoCD UI:

```powershell
kubectl port-forward svc/argocd-server -n argocd 8081:443       # https://localhost:8081
```

> [!NOTE]
> **What is not included.** The original AWS design also used *Argo CD Image Updater*, which bumps image tags in Git when CI pushes a new image. That chain (build image → push to GHCR → update tag → sync) needs services built from this repo's own `src/`. The 11 services here come prebuilt from upstream, so there is no image to build yet. The Git → cluster half of CD is fully working; the image half is on the [Roadmap](#roadmap).

---

## Autoscaling (HPA)

The frontend is the entry point for every visitor, so it is the pod that benefits from scaling out. The HorizontalPodAutoscaler watches its CPU through **metrics-server** and adds replicas when average CPU use goes above **70%** of the pod's CPU request.

```mermaid
flowchart LR
    L["Traffic on the frontend"]:::cyan --> P["frontend pod<br/>CPU rises"]:::green
    P --> M["metrics-server<br/>reads kubelet stats"]:::purple
    M --> H{"HPA controller<br/>(checks every ~15s)<br/>avg CPU over 70%?"}:::purple
    H -- "yes" --> S["Deployment replicas<br/>1 to 3"]:::orange
    S --> N["New frontend pods<br/>join the Service"]:::green
    H -- "no, then calm for ~5 min" --> D["Scale back down<br/>towards 1"]:::dim
    classDef cyan fill:#0b3a40,stroke:#39c5cf,color:#e6edf3
    classDef green fill:#0e4429,stroke:#3fb950,color:#e6edf3
    classDef purple fill:#2e1f5e,stroke:#bc8cff,color:#e6edf3
    classDef orange fill:#4a2a0a,stroke:#f0883e,color:#e6edf3
    classDef dim fill:#21262d,stroke:#8b949e,color:#e6edf3
```

```yaml
# k8s/overlays/kind/hpa.yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: frontend
  namespace: boutique
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: frontend
  minReplicas: 1
  maxReplicas: 3
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 70
```

Two constraints shaped the numbers: `maxReplicas: 3` keeps the demo inside the laptop's RAM, and `70%` is a realistic production-style target (a very low value would only be useful to force a demo).

### Try it yourself: a small load test

```powershell
# Terminal 1: watch the autoscaler
kubectl get hpa -n boutique -w

# Terminal 2: generate load from inside the cluster
kubectl run load-test -n boutique --image=busybox:1.36 --restart=Never -- /bin/sh -c "for i in 1 2 3 4; do (while true; do wget -q -O- http://frontend/ >/dev/null; done) & done; wait"

# Terminal 3: watch the frontend pods
kubectl get pods -n boutique -l app=frontend -w

# Stop the load (important on a small machine)
kubectl delete pod load-test -n boutique
```

Expected behaviour: `TARGETS` rises above `70%`, `REPLICAS` goes from `1` towards `3`, and after the load stops it returns to `1` once the scale-down stabilisation window (about 5 minutes) passes.

> [!TIP]
> Because the HPA is managed by ArgoCD, change `minReplicas` / `maxReplicas` in `hpa.yaml` and **push**. Editing it with `kubectl edit` would be reverted by `selfHeal`.

---

## Monitoring and alerting

A deliberately small stack: three Helm releases-worth of components with tight memory limits, because the laptop has to run the shop and the monitoring together.

```mermaid
flowchart LR
    subgraph SRC["What is observed"]
        app["boutique pods"]:::green
        ksm["kube-state-metrics<br/>object state: pods, restarts"]:::purple
    end
    prom["Prometheus<br/>scrape, store 1 day,<br/>evaluate rules"]:::purple
    rule["Alert rule<br/>PodRestartingTooMuch"]:::red
    am["Alertmanager<br/>group and route"]:::pink
    gf["Grafana<br/>dashboard 13332"]:::orange
    me["You<br/>localhost:3000 / :9090 / :9093"]:::cyan
    app --> prom
    ksm --> prom
    prom --> rule --> am
    prom -- "PromQL" --> gf
    gf --> me
    am --> me
    classDef green fill:#0e4429,stroke:#3fb950,color:#e6edf3
    classDef purple fill:#2e1f5e,stroke:#bc8cff,color:#e6edf3
    classDef red fill:#5c1d1d,stroke:#f85149,color:#e6edf3
    classDef pink fill:#5a1f3d,stroke:#f778ba,color:#e6edf3
    classDef orange fill:#4a2a0a,stroke:#f0883e,color:#e6edf3
    classDef cyan fill:#0b3a40,stroke:#39c5cf,color:#e6edf3
```

| Component | Purpose | Memory request / limit |
|---|---|---|
| `prometheus-server` | Scrapes metrics, keeps 1 day, evaluates rules | 200 Mi / 400 Mi |
| `prometheus-alertmanager` | Receives and groups firing alerts | 32 Mi / 64 Mi |
| `prometheus-kube-state-metrics` | Exposes Kubernetes object state (restart counts, readiness) | chart default |
| `grafana` | Dashboards | 100 Mi / 200 Mi |
| Disabled on purpose | node-exporter, pushgateway, persistent volumes, the operator | saves RAM |

<details>
<summary><b>observability/kind/prometheus-lite-values.yaml</b></summary>

```yaml
alertmanager:
  enabled: true
  persistence:
    enabled: false
  resources:
    requests: { cpu: 10m, memory: 32Mi }
    limits:   { memory: 64Mi }
prometheus-pushgateway:
  enabled: false
prometheus-node-exporter:
  enabled: false
kube-state-metrics:
  enabled: true
server:
  retention: 1d
  persistentVolume:
    enabled: false
  resources:
    requests: { cpu: 50m, memory: 200Mi }
    limits:   { memory: 400Mi }
serverFiles:
  alerting_rules.yml:
    groups:
      - name: boutique
        rules:
          - alert: PodRestartingTooMuch
            expr: increase(kube_pod_container_status_restarts_total{namespace="boutique"}[15m]) > 3
            for: 1m
            labels:
              severity: warning
            annotations:
              summary: "Pod {{ $labels.pod }} restarted more than 3 times in 15m"
```

</details>

<details>
<summary><b>observability/kind/grafana-lite-values.yaml</b></summary>

```yaml
adminPassword: admin          # local demo only; never do this on a shared cluster
persistence:
  enabled: false
resources:
  requests: { cpu: 50m, memory: 100Mi }
  limits:   { memory: 200Mi }
datasources:
  datasources.yaml:
    apiVersion: 1
    datasources:
      - name: Prometheus
        type: prometheus
        url: http://prometheus-server.monitoring.svc.cluster.local
        isDefault: true
readinessProbe:
  httpGet: { path: /api/health, port: 3000 }
  initialDelaySeconds: 30
  timeoutSeconds: 10
  failureThreshold: 10
livenessProbe:
  httpGet: { path: /api/health, port: 3000 }
  initialDelaySeconds: 90
  timeoutSeconds: 10
  failureThreshold: 10
```

</details>

### Open the tools

| Tool | Command | URL | Login |
|---|---|---|---|
| Grafana | `kubectl port-forward svc/grafana -n monitoring 3000:80` | http://localhost:3000 | `admin` / `admin` |
| Prometheus | `kubectl port-forward svc/prometheus-server -n monitoring 9090:80` | http://localhost:9090/alerts | none |
| Alertmanager | `kubectl port-forward svc/prometheus-alertmanager -n monitoring 9093:9093` | http://localhost:9093 | none |

In Grafana: **Dashboards, New, Import**, enter ID [`13332`](https://grafana.com/grafana/dashboards/13332) (kube-state-metrics), pick the Prometheus data source. This dashboard shows pods, deployments and restarts, which is exactly what this cluster exposes. (Dashboards built on node-exporter would be empty because node-exporter is disabled.)

> [!NOTE]
> The alert has no receiver such as Slack or email configured, so it is **visible** in Prometheus (`/alerts`) and Alertmanager but is not sent anywhere. "No alert groups found" in Alertmanager simply means nothing is firing, which is the healthy state.

---

## Troubleshooting log

Real problems met while building this, in the order they happened. This is the most valuable part of the project.

| # | Symptom | Root cause | Fix |
|---|---|---|---|
| 1 | AWS CLI installer exit code `1603` | MSI failed mid-install (permissions or leftover install) | Retried from an elevated shell; installation succeeded |
| 2 | `terraform` "not recognized" right after install | New `PATH` not yet visible to the open VS Code terminal | Installed with `--scope user`, reopened VS Code |
| 3 | `terraform plan`: `OptInRequired` | AWS account not activated for EC2 (no payment method) | Moved the project to `kind`; Terraform kept for later |
| 4 | Docker: "Not enough memory ... DockerDesktopVM" | Backend was Hyper-V, which reserves fixed RAM | Enabled WSL2 (`WslEngineEnabled: true`), installed WSL |
| 5 | Docker engine "stopped", API `500`, log "waiting for init control API" | Stale `docker-desktop` WSL distro from the Hyper-V era | `wsl --shutdown`, `wsl --unregister docker-desktop`, reopened Docker |
| 6 | Pulls failed with a read-only filesystem | System drive was full | Freed space and moved Docker's data location to another drive |
| 7 | `helm` "not recognized" in every new terminal | Helm directory missing from the user `PATH` | Added its directory permanently with `[Environment]::SetEnvironmentVariable` |
| 8 | ArgoCD: "Repository not found" | Wrong `repoURL`, and the repo was private | Fixed the URL and made the repo public |
| 9 | Kustomize: "file is not in or below" | An overlay cannot reference files outside its directory | Copied `namespace.yaml` into the overlay |
| 10 | `monitoring-kube-prometheus-operator` in `CrashLoopBackOff`, **exit code 139**, no logs | Segmentation fault in the operator container, on a machine already out of RAM | Dropped kube-prometheus-stack; used plain Prometheus and Grafana charts |
| 11 | `adservice`, `cartservice`, `emailservice`, `recommendationservice`, later `currencyservice`, `paymentservice` in `CrashLoopBackOff`, exit codes **137 / 143** | The default probe timeout is **1 second**; a slow node cannot answer a gRPC health check that fast, so the **kubelet kills healthy pods** | `probes-patch.yaml`: liveness timeout 5s, failure threshold 6, readiness timeout 5s, applied through Git |
| 12 | Grafana restarting, `connection refused` on port-forward | Same slow-start problem, plus a tight memory limit | Longer probe delays and timeouts in the Grafana values |
| 13 | After a reboot, many pods `0/1` with extra restarts | Everything starts at once on a RAM-limited machine | Wait 5 minutes; pause monitoring with `--replicas=0` while the app settles |
| 14 | `Could not find a part of the path ...\k8s\overlays\kind` | Command run from the parent folder of the project | `cd` into the project root first |

### Reading exit codes

| Exit code | Meaning | Typical cause here |
|---|---|---|
| `137` | Killed (SIGKILL): out-of-memory **or** killed by kubelet after failed probes | Probe timeout or memory limit |
| `143` | Terminated (SIGTERM) | Kubelet restart after a failed liveness probe |
| `139` | Segmentation fault | Corrupt or incompatible image/binary under memory pressure |

<details>
<summary><b>The probe fix, in full (k8s/overlays/kind/probes-patch.yaml)</b></summary>

```yaml
- op: add
  path: /spec/template/spec/containers/0/livenessProbe/timeoutSeconds
  value: 5
- op: add
  path: /spec/template/spec/containers/0/livenessProbe/failureThreshold
  value: 6
- op: add
  path: /spec/template/spec/containers/0/readinessProbe/timeoutSeconds
  value: 5
```

It is a JSON 6902 patch applied to six Deployments from `kustomization.yaml`. Because it lives in Git, ArgoCD rolled out new pods by itself. The new pods came up `1/1 Running` with 0 restarts.

</details>

---

## Resource budget

The whole platform runs on a **Windows 10 laptop with 7.9 GB of RAM**, which is the real constraint behind most design decisions.

| Decision | Reason |
|---|---|
| kind instead of a multi-node cluster | One node keeps the control plane's overhead low |
| WSL2 backend instead of Hyper-V | Memory is used on demand, not reserved up front |
| Removed `loadgenerator` | It burns CPU continuously |
| Plain Prometheus + Grafana, no operator | The operator stack pushed the machine out of memory |
| node-exporter off, 1-day retention, no PVCs | Less memory and no disk |
| Explicit memory limits on monitoring pods | A single pod can no longer starve the app |
| ELK skipped | Elasticsearch alone wants more than 1 GB |
| Pause monitoring when needed | `kubectl scale deploy grafana prometheus-server prometheus-kube-state-metrics -n monitoring --replicas=0` |

```powershell
# Watch the machine
Get-CimInstance Win32_OperatingSystem | Select @{n='FreeGB';e={[math]::Round($_.FreePhysicalMemory/1MB,1)}}
docker stats --no-stream
```

---

## Quick start

Reproduce the platform on your own machine (Windows, macOS or Linux with Docker).

**Prerequisites:** Docker Desktop, `kind`, `kubectl`, `helm`, Git, about 8 GB of RAM.

```bash
# 1. Cluster
kind create cluster --name boutique --image kindest/node:v1.31.0

# 2. ArgoCD
helm repo add argo https://argoproj.github.io/argo-helm && helm repo update
helm install argocd argo/argo-cd -n argocd --create-namespace

# 3. Point ArgoCD at the overlay (edit repoURL to your own repository first)
kubectl apply -f argocd/boutique-app-kind.yaml
kubectl get applications -n argocd

# 4. Metrics for the HPA
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm install metrics-server metrics-server/metrics-server -n kube-system \
  --set "args={--kubelet-insecure-tls}"

# 5. Open the store
kubectl port-forward svc/frontend -n boutique 8080:80      # http://localhost:8080
```

Optional monitoring: see [Phase 10](#phase-10-monitoring-and-a-change-of-plan).

> [!IMPORTANT]
> ArgoCD pulls from the repository named in `argocd/boutique-app-kind.yaml`. If you fork or copy this project, change `repoURL` to your own public repository, otherwise ArgoCD will keep syncing from the original.

Clean up everything:

```bash
kind delete cluster --name boutique
```

---

## Roadmap

- [x] Terraform for VPC, EKS and bastion written (`init` OK, plan lists 37 resources)
- [x] Local Kubernetes cluster with kind on Docker Desktop (WSL2)
- [x] Online Boutique deployed through a Kustomize overlay
- [x] GitOps with ArgoCD (automated sync, prune, selfHeal)
- [x] CI: manifest validation with GitHub Actions
- [x] Autoscaling: HPA on the frontend, metrics-server
- [x] Monitoring: Prometheus, Grafana, kube-state-metrics
- [x] Alerting: Alertmanager and a pod-restart rule
- [x] Probe tuning for slow nodes, delivered through Git
- [ ] Alert receiver (Slack or email) for Alertmanager
- [ ] Apply Terraform on AWS (EKS, Gateway API, ExternalDNS) once a payment method is available
- [ ] Build and push own images to GHCR from `src/`, plus Argo CD Image Updater (completes CI → image → CD)
- [ ] Lighter logging stack (for example Loki) in place of ELK
- [ ] Policy and security checks in CI (image scanning, manifest policy)

---

## Credits and license

- **Application:** [Online Boutique](https://github.com/GoogleCloudPlatform/microservices-demo) by Google Cloud Platform, licensed under Apache 2.0. The 11 services are used unmodified at **v0.10.2**.
- **This repository:** the platform layer (Kustomize overlay and patches, ArgoCD wiring, HPA, CI workflow, monitoring and alerting configuration, Terraform for AWS) and the documentation.

### References

[kind](https://kind.sigs.k8s.io/) · [Kustomize](https://kustomize.io/) · [Argo CD](https://argo-cd.readthedocs.io/) · [Helm](https://helm.sh/) · [metrics-server](https://github.com/kubernetes-sigs/metrics-server) · [Prometheus](https://prometheus.io/) · [Grafana dashboard 13332](https://grafana.com/grafana/dashboards/13332) · [kubeconform](https://github.com/yannh/kubeconform) · [GitHub Actions](https://docs.github.com/actions) · [Terraform AWS EKS module](https://github.com/terraform-aws-modules/terraform-aws-eks)

<div align="center">

<sub>Built step by step as a hands-on DevOps project. Every problem in the <a href="#troubleshooting-log">troubleshooting log</a> actually happened.</sub>

</div>

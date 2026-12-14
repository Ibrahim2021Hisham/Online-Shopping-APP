# Project Progress

GitOps-driven microservices platform (Online Boutique), built step by step.

## Status

| Area | State | Notes |
|---|---|---|
| Terraform (VPC, EKS, bastion) | Ready, not applied | `init` and `plan` pass (37 resources). Apply postponed until an AWS payment method is available. |
| Local cluster (kind) | Done | Cluster `boutique`, 11 services running. |
| GitOps (ArgoCD) | Done | App `boutique-kind` Synced/Healthy, automated sync with prune and selfHeal. |
| CI (GitHub Actions) | Done | `validate-manifests` builds the kustomize overlay and validates it with kubeconform. |
| Autoscaling | Done | HPA on frontend (1-3 replicas, 70% CPU), verified with a load test. |
| Monitoring | Done | Lightweight Prometheus, Grafana, Alertmanager (no operator). |
| Alerting | Done | `PodRestartingTooMuch`: more than 3 restarts in 15m in `boutique`. |
| Logging (ELK) | Skipped | Too heavy for a 7.9 GB machine. |

## Lessons learned

- On a slow node, default gRPC probe timeout (1s) kills healthy pods. Fixed with a kustomize JSON patch (`probes-patch.yaml`) on 6 services, applied through Git, not `kubectl edit`.
- kube-prometheus-stack operator crashed (exit 139) and the full stack exhausted RAM. Replaced with the plain Prometheus and Grafana charts.
- Monitoring can be paused with `kubectl scale ... --replicas=0` when memory is tight.

## Next

- Apply Terraform on AWS (EKS, Gateway API, ExternalDNS) when a card is available.
- Build and push images to GHCR from `src/` once own services exist.
- Optional: lighter logging stack instead of ELK.

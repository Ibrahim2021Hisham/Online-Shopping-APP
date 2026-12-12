# Boutique Platform (my own build)

A GitOps platform on AWS EKS. The app is Google's open-source Online Boutique
(Apache 2.0); the **infrastructure, CI/CD, GitOps and observability are mine**.

```
terraform/       VPC + EKS + bastion
k8s/platform/    Gateway API, ExternalDNS, ArgoCD config
k8s/app/         Kustomize: upstream app + my HTTPRoute
argocd/          ArgoCD Application
observability/   Alertmanager->Slack, Grafana route
scaling/         HPA
.github/         CI workflow
```

Replace everywhere: `yourdomain.com`, `<ACM_CERT_ARN>`, `<YOUR_USERNAME>`.

## 0. Prereqs
AWS account, a Route 53 domain, an ACM cert for `*.yourdomain.com` (same region),
GitHub account. Install: git, aws cli, terraform, VS Code (+ HashiCorp Terraform,
YAML, Kubernetes, Remote - SSH).

## 1. Push to your own GitHub repo
```bash
git init && git add . && git commit -m "init"
gh repo create boutique-platform --public --source=. --push   # or create on github.com
```

## 2. Infrastructure
```bash
aws configure
cd terraform
cp terraform.tfvars.example terraform.tfvars   # put your IP: https://checkip.amazonaws.com
terraform init && terraform plan && terraform apply
```
Note outputs: `bastion_public_ip`, `cluster_name`, `vpc_id`. `bastion-key.pem` appears here.

## 3. Bastion (VS Code Remote-SSH)
`~/.ssh/config`:
```
Host bastion
  HostName <bastion_public_ip>
  User ubuntu
  IdentityFile <path>/terraform/bastion-key.pem
```
F1 -> Remote-SSH: Connect to Host -> bastion. Install awscli, kubectl, helm, eksctl, then:
```bash
aws configure
aws eks update-kubeconfig --region us-east-1 --name boutique-cluster
kubectl get nodes        # 2 Ready
```
Clone your repo on the bastion.

## 4. Platform layer
```bash
# AWS Load Balancer Controller (follow AWS docs for IAM policy + iamserviceaccount)
helm repo add eks https://aws.github.io/eks-charts && helm repo update
helm upgrade -i aws-load-balancer-controller eks/aws-load-balancer-controller -n kube-system \
  --set clusterName=boutique-cluster --set region=us-east-1 --set vpcId=<vpc_id> \
  --set serviceAccount.create=false --set serviceAccount.name=aws-load-balancer-controller \
  --set controllerConfig.featureGates.ALBGatewayAPI=true

# Gateway API CRDs
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.3.0/standard-install.yaml
kubectl apply -f https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/main/config/crd/gateway/gateway-crds.yaml

kubectl apply -f k8s/platform/gateway.yaml
```
ExternalDNS (policy -> pod identity -> helm):
```bash
aws iam create-policy --policy-name AllowExternalDNSUpdates --policy-document file://k8s/platform/external-dns-policy.json
kubectl create ns external-dns
eksctl create podidentityassociation --cluster boutique-cluster --namespace external-dns \
  --service-account-name external-dns --role-name external-dns-role \
  --permission-policy-arns <POLICY_ARN>
helm repo add external-dns https://kubernetes-sigs.github.io/external-dns/
helm upgrade -i external-dns external-dns/external-dns -n external-dns -f k8s/platform/external-dns-values.yaml
```
ArgoCD:
```bash
helm repo add argo https://argoproj.github.io/argo-helm
helm upgrade -i argo-cd argo/argo-cd -n argocd --create-namespace -f k8s/platform/argocd-values.yaml
kubectl apply -f k8s/platform/argocd-targetgroup.yaml
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
```
Open https://argocd.yourdomain.com (user `admin`).

## 5. Deploy the app via GitOps
```bash
kubectl apply -f argocd/boutique-app.yaml
```
Open https://shop.yourdomain.com.

## 6. CI (for your own services)
Put any service you write in `src/<name>/` with a Dockerfile. Pushes to `main`
build, scan and push to `ghcr.io/<you>/boutique/<name>:sha-<commit>`. Then enable
the `images:` block in `k8s/app/kustomization.yaml`.

## 7. Observability, scaling
```bash
kubectl create ns monitoring
kubectl create secret generic alertmanager-slack-webhook -n monitoring --from-literal=slack-webhook-url='<URL>'
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm upgrade -i kps prometheus-community/kube-prometheus-stack -n monitoring -f observability/alertmanager-values.yaml
kubectl apply -f observability/grafana-route.yaml

helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm upgrade -i metrics-server metrics-server/metrics-server -n kube-system
kubectl apply -f scaling/frontend-hpa.yaml
```

## 8. Cleanup (costs real money!)
Delete the ALB + its security groups in the AWS console first (they were created by the
controller, not Terraform), then:
```bash
cd terraform && terraform destroy
```

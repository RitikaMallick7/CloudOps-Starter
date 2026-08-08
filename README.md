# CloudOps Starter

A small end-to-end cloud infrastructure project: a containerized API,
provisioned onto AWS EKS entirely through Terraform, deployed and
updated automatically via a GitHub Actions CI/CD pipeline.

Built to demonstrate the core loop an Associate Cloud Engineer works in
day to day: **code → container → infrastructure-as-code → orchestration →
automated deploy**, using tools that show up directly in cloud/platform
engineering job postings (AWS, Kubernetes/EKS, Terraform, ECR, GitHub
Actions, OIDC federation instead of static credentials).

## Architecture

```
                ┌────────────────────┐
   git push ──▶ │   GitHub Actions   │
                └─────────┬──────────┘
                          │  OIDC (no long-lived AWS keys)
                          ▼
         ┌────────────────────────────────┐
         │             AWS                │
         │  ┌───────────┐   ┌───────────┐ │
         │  │    VPC    │   │    ECR    │ │
         │  │ 2 AZs,    │   │  image    │ │
         │  │ public +  │   │  registry │ │
         │  │ private   │   └─────┬─────┘ │
         │  │ subnets   │         │       │
         │  └─────┬─────┘         │       │
         │        ▼               ▼       │
         │  ┌─────────────────────────┐   │
         │  │      EKS Cluster        │   │
         │  │  Deployment (2+ pods)   │   │
         │  │  Service (LoadBalancer) │   │
         │  │  HPA (autoscale 2-6)    │   │
         │  └─────────────────────────┘   │
         └────────────────────────────────┘
```

## Stack

- **Flask** — minimal API with `/healthz`, `/readyz`, `/info` endpoints
  (used as liveness/readiness probe targets, not just placeholders)
- **Docker** — multi-stage build, runs as non-root, has a `HEALTHCHECK`
- **Terraform** — VPC, ECR, and EKS provisioned via the community
  `terraform-aws-modules`, remote state in S3 with DynamoDB locking
- **Kubernetes** — Deployment (rolling updates, resource limits, probes),
  Service, and a HorizontalPodAutoscaler
- **GitHub Actions** — build → smoke-test → `terraform apply` → push
  image to ECR → deploy to EKS, authenticated via **OIDC federation**
  (no static AWS access keys stored in CI)

## Repo layout

```
app/            Flask application + dependencies
Dockerfile      Multi-stage build for the app image
terraform/      VPC, ECR, EKS, IAM/OIDC role, outputs
k8s/            Deployment, Service, HorizontalPodAutoscaler
.github/workflows/ci-cd.yml   Build/test/provision/deploy pipeline
```

## Running locally

```bash
docker build -t cloudops-starter .
docker run -p 8080:8080 cloudops-starter
curl localhost:8080/healthz
```

## Deploying the real infrastructure

1. One-time bootstrap (creates the S3 bucket + DynamoDB table used for
   Terraform remote state — only needs to be done once, manually):
   ```bash
   aws s3 mb s3://cloudops-starter-tfstate
   aws dynamodb create-table \
     --table-name cloudops-starter-tf-locks \
     --attribute-definitions AttributeName=LockID,AttributeType=S \
     --key-schema AttributeName=LockID,KeyType=HASH \
     --billing-mode PAY_PER_REQUEST
   ```
2. Update `terraform/eks.tf` — replace `YOUR_GH_ORG` in the OIDC trust
   policy with your actual GitHub org/user so the role can only be
   assumed by *this* repo's workflows.
3. Add `AWS_GITHUB_ACTIONS_ROLE_ARN` as a GitHub Actions secret (the
   role ARN is a Terraform output after the first manual apply).
4. Push to `main` — the pipeline provisions the cluster and deploys
   the app automatically from then on.

```bash
cd terraform
terraform init
terraform apply   # first run: do this manually to create the OIDC role
```

## What I'd improve next

- Split Terraform into per-environment workspaces (dev/staging/prod)
- Add `terraform plan` as a required PR check with output posted as a
  PR comment, and only `apply` on merge to `main`
- Move from a public LoadBalancer Service to an Ingress + ALB with TLS
- Add Prometheus/Grafana or CloudWatch Container Insights for observability
- Add `kube-linter`/`checkov` scanning of manifests and Terraform in CI

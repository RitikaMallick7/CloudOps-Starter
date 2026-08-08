output "ecr_repository_url" {
  description = "URL of the ECR repository to push Docker images to"
  value       = aws_ecr_repository.app.repository_url
}

output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "EKS cluster API endpoint"
  value       = module.eks.cluster_endpoint
}

output "region" {
  description = "AWS region the cluster was deployed in"
  value       = var.aws_region
}

output "github_actions_role_arn" {
  description = "IAM role ARN for GitHub Actions to assume via OIDC"
  value       = aws_iam_role.github_actions_deploy.arn
}

output "eks_cluster_name" {
  value = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "rds_mysql_endpoint" {
  description = "Endpoint for the RDS MySQL instance"
  value       = aws_db_instance.mysql.endpoint
}

output "rds_postgres_endpoint" {
  description = "Endpoint for the RDS PostgreSQL instance"
  value       = aws_db_instance.postgres.endpoint
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.carts.name
}

output "developer_iam_user_name" {
  description = "IAM user name for the developer"
  value       = aws_iam_user.developer.name
}

output "developer_iam_access_key_id" {
  description = "Access key ID for the developer IAM user"
  value       = aws_iam_access_key.developer.id
  sensitive   = true
}

output "developer_iam_access_key_secret" {
  description = "Secret access key for the developer IAM user"
  value       = aws_iam_access_key.developer.secret
  sensitive   = true
}

output "region" { value = var.region }
output "name" { value = var.name }
output "vpc_id" { value = data.aws_vpc.default.id }
output "cluster_name" { value = aws_eks_cluster.this.name }
output "cluster_endpoint" { value = aws_eks_cluster.this.endpoint }
output "cluster_ca" { value = aws_eks_cluster.this.certificate_authority[0].data }
output "db_host" { value = aws_db_instance.mysql.address }
output "db_name" { value = aws_db_instance.mysql.db_name }
output "db_user" { value = aws_db_instance.mysql.username }
output "backup_bucket" { value = aws_s3_bucket.backup.bucket }

output "db_password" {
  value     = random_password.db.result
  sensitive = true
}

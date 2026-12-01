variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "name" {
  type    = string
  default = "easycrud"
}

variable "k8s_version" {
  type        = string
  default     = "1.35"
  description = "Must be a version Canonical publishes an Ubuntu EKS AMI for"
}

variable "node_instance_type" {
  type    = string
  default = "c7i-flex.large"
}

variable "node_count" {
  type    = number
  default = 2
}

variable "db_instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "db_backup_retention_days" {
  type        = number
  default     = 1
  description = "RDS automated backups. Free plan accounts may reject values above 1."
}

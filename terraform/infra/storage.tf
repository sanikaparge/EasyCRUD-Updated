resource "aws_ecr_repository" "app" {
  for_each     = toset(["backend", "frontend"])
  name         = "${var.name}-${each.value}"
  force_delete = true

  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_s3_bucket" "backup" {
  bucket_prefix = "${var.name}-db-backups-"
  force_destroy = true # destroy also deletes the backups
}

resource "aws_s3_bucket_public_access_block" "backup" {
  bucket                  = aws_s3_bucket.backup.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "backup" {
  bucket = aws_s3_bucket.backup.id

  rule {
    id     = "expire-old-backups"
    status = "Enabled"
    filter {
      prefix = "backups/"
    }
    expiration {
      days = 30
    }
  }
}

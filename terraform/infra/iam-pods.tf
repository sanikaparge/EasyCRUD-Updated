# EKS Pod Identity: pods get AWS permissions without any access keys
resource "aws_iam_role" "pod" {
  for_each = toset(["ebs-csi", "lb-controller", "jenkins-agent", "db-backup"])
  name     = "${var.name}-${each.value}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = ["sts:AssumeRole", "sts:TagSession"]
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ebs_csi" {
  role       = aws_iam_role.pod["ebs-csi"].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}

resource "aws_iam_policy" "lb_controller" {
  name   = "${var.name}-lb-controller"
  policy = file("${path.module}/lb-controller-policy.json")
}

resource "aws_iam_role_policy_attachment" "lb_controller" {
  role       = aws_iam_role.pod["lb-controller"].name
  policy_arn = aws_iam_policy.lb_controller.arn
}

resource "aws_iam_role_policy" "jenkins_agent" {
  name = "push-images"
  role = aws_iam_role.pod["jenkins-agent"].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
        ]
        Resource = [for r in aws_ecr_repository.app : r.arn]
      },
    ]
  })
}

resource "aws_iam_role_policy" "db_backup" {
  name = "backup-bucket"
  role = aws_iam_role.pod["db-backup"].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.backup.arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:PutObject", "s3:GetObject"]
        Resource = "${aws_s3_bucket.backup.arn}/*"
      },
    ]
  })
}

# The EBS CSI association is declared on its add-on in eks.tf
resource "aws_eks_pod_identity_association" "this" {
  for_each = {
    lb-controller = { namespace = "kube-system", service_account = "aws-load-balancer-controller" }
    jenkins-agent = { namespace = "jenkins", service_account = "jenkins-agent" }
    db-backup     = { namespace = "easycrud", service_account = "db-backup" }
  }

  cluster_name    = aws_eks_cluster.this.name
  namespace       = each.value.namespace
  service_account = each.value.service_account
  role_arn        = aws_iam_role.pod[each.key].arn
}

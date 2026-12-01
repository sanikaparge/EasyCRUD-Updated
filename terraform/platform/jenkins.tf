resource "kubernetes_namespace_v1" "jenkins" {
  metadata {
    name = "jenkins"
  }
}

# Identity of the temporary build pods (replaces a Jenkins agent server)
resource "kubernetes_service_account_v1" "jenkins_agent" {
  metadata {
    name      = "jenkins-agent"
    namespace = kubernetes_namespace_v1.jenkins.metadata[0].name
  }
}

# Build pods may deploy into the app namespace only
resource "kubernetes_role_v1" "deployer" {
  metadata {
    name      = "jenkins-deployer"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  rule {
    api_groups = ["", "apps", "autoscaling", "policy", "networking.k8s.io", "batch"]
    resources = [
      "services", "configmaps", "pods", "pods/log", "events",
      "deployments", "replicasets", "horizontalpodautoscalers",
      "poddisruptionbudgets", "ingresses", "cronjobs", "jobs",
    ]
    verbs = ["get", "list", "watch", "create", "update", "patch"]
  }
}

resource "kubernetes_role_binding_v1" "deployer" {
  metadata {
    name      = "jenkins-deployer"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role_v1.deployer.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account_v1.jenkins_agent.metadata[0].name
    namespace = kubernetes_namespace_v1.jenkins.metadata[0].name
  }
}

resource "helm_release" "jenkins" {
  name       = "jenkins"
  namespace  = kubernetes_namespace_v1.jenkins.metadata[0].name
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = "5.14.7"
  timeout    = 900

  values = [templatefile("${path.module}/jenkins-values.yaml.tftpl", {
    git_repo_url = var.git_repo_url
    git_branch   = var.git_branch
  })]

  depends_on = [kubernetes_storage_class_v1.gp3, helm_release.lb_controller]
}

resource "kubernetes_ingress_v1" "jenkins" {
  metadata {
    name      = "jenkins"
    namespace = kubernetes_namespace_v1.jenkins.metadata[0].name
    annotations = {
      "alb.ingress.kubernetes.io/scheme"           = "internet-facing"
      "alb.ingress.kubernetes.io/target-type"      = "ip"
      "alb.ingress.kubernetes.io/inbound-cidrs"    = var.admin_cidr
      "alb.ingress.kubernetes.io/healthcheck-path" = "/login"
    }
  }

  spec {
    ingress_class_name = "alb"
    rule {
      http {
        path {
          path      = "/"
          path_type = "Prefix"
          backend {
            service {
              name = "jenkins"
              port {
                number = 8080
              }
            }
          }
        }
      }
    }
  }

  wait_for_load_balancer = true

  depends_on = [helm_release.jenkins, helm_release.lb_controller]
}

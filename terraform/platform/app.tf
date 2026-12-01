resource "kubernetes_namespace_v1" "app" {
  metadata {
    name = "easycrud"
  }
}

resource "kubernetes_config_map_v1" "app" {
  metadata {
    name      = "app-config"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  data = {
    DB_HOST       = local.infra.db_host
    DB_PORT       = "3306"
    DB_NAME       = local.infra.db_name
    DB_USER       = local.infra.db_user
    AWS_REGION    = local.infra.region
    BACKUP_BUCKET = local.infra.backup_bucket
  }
}

resource "kubernetes_secret_v1" "db" {
  metadata {
    name      = "db-secret"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  data = {
    DB_PASS = local.infra.db_password
  }
}

resource "kubernetes_service_account_v1" "backup" {
  metadata {
    name      = "db-backup"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }
}

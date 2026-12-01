output "jenkins_url" {
  value = "http://${kubernetes_ingress_v1.jenkins.status[0].load_balancer[0].ingress[0].hostname}"
}

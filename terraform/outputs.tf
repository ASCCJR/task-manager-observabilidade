output "cluster_name" {
  description = "Nome do cluster k3d criado."
  value       = var.cluster_name
}

output "kubeconfig_path" {
  description = "Caminho absoluto do kubeconfig gerado."
  value       = local.kubeconfig_path
}

output "task_manager_url" {
  description = "Endereco local do Task Manager."
  value       = "http://localhost:${var.app_host_port}"
}

output "grafana_url" {
  description = "Endereco usado depois de iniciar o port-forward do Grafana."
  value       = "http://localhost:3001"
}

output "commands" {
  description = "Comandos uteis para validar e acessar o ambiente."
  value = {
    nodes             = "${var.kubectl_command} --kubeconfig=${local.kubeconfig_path} get nodes -o wide"
    app               = "${var.kubectl_command} --kubeconfig=${local.kubeconfig_path} get deployment,pods,service -l app=task-manager -o wide"
    monitoring        = "${var.kubectl_command} --kubeconfig=${local.kubeconfig_path} get pods -n monitoring"
    helm_releases     = "${var.kubectl_command} --kubeconfig=${local.kubeconfig_path} get secrets -n monitoring -l owner=helm"
    grafana_forward   = "${var.kubectl_command} --kubeconfig=${local.kubeconfig_path} port-forward service/monitoring-grafana 3001:80 -n monitoring"
    grafana_password  = "${var.kubectl_command} --kubeconfig=${local.kubeconfig_path} get secret monitoring-grafana -n monitoring -o jsonpath='{.data.admin-password}' | base64 --decode; echo"
    prometheus_access = "${var.kubectl_command} --kubeconfig=${local.kubeconfig_path} port-forward service/monitoring-kube-prometheus-prometheus 9090:9090 -n monitoring"
    loki_logs         = "${var.kubectl_command} --kubeconfig=${local.kubeconfig_path} logs -n monitoring -l app=promtail --tail=50"
  }
}

output "kubeconfig" {
  description = "Conteudo do kubeconfig, marcado como sensivel."
  value       = try(file(local.kubeconfig_path), "O kubeconfig sera gerado durante o terraform apply.")
  sensitive   = true
}

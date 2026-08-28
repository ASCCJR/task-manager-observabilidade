variable "cluster_name" {
  description = "Nome do cluster k3d criado para a atividade."
  type        = string
  default     = "devops-aula"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*$", var.cluster_name))
    error_message = "cluster_name deve conter apenas letras minusculas, numeros e hifens."
  }
}

variable "node_count" {
  description = "Quantidade de worker nodes (agents) do cluster k3d."
  type        = number
  default     = 2

  validation {
    condition     = var.node_count >= 1 && var.node_count <= 5
    error_message = "node_count deve estar entre 1 e 5."
  }
}

variable "kubeconfig_path" {
  description = "Caminho, relativo ao diretorio terraform, no qual o kubeconfig sera salvo."
  type        = string
  default     = "./kubeconfig"
}

variable "k3d_wait" {
  description = "Determina se o k3d aguarda o cluster ficar pronto."
  type        = bool
  default     = true
}

variable "app_host_port" {
  description = "Porta local usada para acessar o Task Manager."
  type        = number
  default     = 3000

  validation {
    condition     = var.app_host_port >= 1024 && var.app_host_port <= 65535
    error_message = "app_host_port deve estar entre 1024 e 65535."
  }
}

variable "task_manager_image" {
  description = "Nome e tag da imagem local importada no k3d."
  type        = string
  default     = "task-manager:local"
}

variable "k3d_command" {
  description = "Comando usado para executar o k3d."
  type        = string
  default     = "k3d"
}

variable "kubectl_command" {
  description = "Comando usado para executar o kubectl."
  type        = string
  default     = "kubectl"
}

variable "docker_command" {
  description = "Comando usado para executar o Docker CLI."
  type        = string
  default     = "docker"
}

variable "kube_prometheus_stack_chart_version" {
  description = "Versao fixada do chart kube-prometheus-stack."
  type        = string
  default     = "87.21.0"
}

variable "loki_stack_chart_version" {
  description = "Versao fixada do chart loki-stack exigido no enunciado."
  type        = string
  default     = "2.10.3"
}

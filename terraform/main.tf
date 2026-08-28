locals {
  project_root    = abspath("${path.module}/..")
  kubeconfig_path = abspath("${path.module}/${var.kubeconfig_path}")
  k8s_dir         = "${local.project_root}/k8s"

  app_source_files = sort(tolist(setunion(
    fileset(local.project_root, "app/**"),
    fileset(local.project_root, "lib/**"),
    fileset(local.project_root, "public/**"),
    toset([
      ".dockerignore",
      "Dockerfile",
      "init-db.js",
      "jsconfig.json",
      "next.config.js",
      "package.json",
      "postcss.config.js",
      "server.js",
      "tailwind.config.js",
    ])
  )))

  app_source_hash = sha256(join("", [
    for file_name in local.app_source_files :
    filesha256("${local.project_root}/${file_name}")
  ]))

  manifest_files = sort(tolist(fileset(local.k8s_dir, "*.yaml")))
  manifests_hash = sha256(join("", [
    for file_name in local.manifest_files :
    filesha256("${local.k8s_dir}/${file_name}")
  ]))
}

provider "helm" {
  kubernetes {
    config_path = local.kubeconfig_path
  }
}

# O k3d nao possui provider Terraform oficial. Conforme demonstrado em aula,
# o Terraform orquestra o ciclo de vida do cluster por meio de local-exec.
resource "null_resource" "k3d_cluster" {
  triggers = {
    cluster_name    = var.cluster_name
    node_count      = tostring(var.node_count)
    app_host_port   = tostring(var.app_host_port)
    kubeconfig_path = local.kubeconfig_path
    k3d_command     = var.k3d_command
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -eu

      CLUSTER_NAME="${var.cluster_name}"
      NODE_COUNT="${var.node_count}"
      APP_PORT="${var.app_host_port}"
      KUBECONFIG_PATH="${local.kubeconfig_path}"

      if ${var.k3d_command} cluster list "$CLUSTER_NAME" --no-headers | awk '{print $1}' | grep -qx "$CLUSTER_NAME"; then
        echo "Cluster k3d $CLUSTER_NAME ja existe; reutilizando."
      else
        ${var.k3d_command} cluster create "$CLUSTER_NAME" \
          --servers 1 \
          --agents "$NODE_COUNT" \
          --port "$APP_PORT:$APP_PORT@loadbalancer" \
          --wait="${var.k3d_wait}" \
          --timeout 180s
      fi

      ${var.k3d_command} kubeconfig get "$CLUSTER_NAME" > "$KUBECONFIG_PATH"
    EOT

    interpreter = ["bash", "-c"]
  }

  provisioner "local-exec" {
    when    = destroy
    command = <<-EOT
      set -eu
      if ${self.triggers.k3d_command} cluster list "${self.triggers.cluster_name}" --no-headers | awk '{print $1}' | grep -qx "${self.triggers.cluster_name}"; then
        ${self.triggers.k3d_command} cluster delete "${self.triggers.cluster_name}"
      fi
    EOT

    interpreter = ["bash", "-c"]
  }
}

# A imagem precisa ser importada porque os nodes do k3d nao enxergam
# automaticamente as imagens existentes no Docker do host.
resource "null_resource" "task_manager_image" {
  depends_on = [null_resource.k3d_cluster]

  triggers = {
    cluster_id      = null_resource.k3d_cluster.id
    app_source_hash = local.app_source_hash
    image_name      = var.task_manager_image
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -eu
      ${var.docker_command} build -t "${var.task_manager_image}" "${local.project_root}"
      ${var.k3d_command} image import "${var.task_manager_image}" --cluster "${var.cluster_name}"
    EOT

    interpreter = ["bash", "-c"]
  }
}

# Aplica os manifests ja preparados para a atividade anterior e aguarda os
# Deployments do PostgreSQL e do Task Manager ficarem disponiveis.
resource "null_resource" "deploy_app" {
  depends_on = [null_resource.task_manager_image]

  triggers = {
    image_id       = null_resource.task_manager_image.id
    manifests_hash = local.manifests_hash
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -eu
      ${var.kubectl_command} --kubeconfig="${local.kubeconfig_path}" apply -f "${local.k8s_dir}"
      ${var.kubectl_command} --kubeconfig="${local.kubeconfig_path}" rollout status deployment/task-manager-db --timeout=240s
      ${var.kubectl_command} --kubeconfig="${local.kubeconfig_path}" rollout status deployment/task-manager --timeout=300s
    EOT

    interpreter = ["bash", "-c"]
  }
}

# Prometheus e Grafana instalados via Helm pelo provider oficial.
resource "helm_release" "kube_prometheus_stack" {
  depends_on = [null_resource.deploy_app]

  name             = "monitoring"
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = var.kube_prometheus_stack_chart_version
  namespace        = "monitoring"
  create_namespace = true

  atomic          = true
  cleanup_on_fail = true
  timeout         = 900
  wait            = true

  values = [
    file("${path.module}/helm/kube-prometheus-stack-values.yaml"),
    yamlencode({
      grafana = {
        # O kube-prometheus-stack habilita o sidecar de dashboards. O ConfigMap
        # rotulado abaixo e criado pelo proprio Helm e carregado pelo sidecar.
        extraObjects = [
          {
            apiVersion = "v1"
            kind       = "ConfigMap"
            metadata = {
              name = "task-manager-grafana-dashboard"
              labels = {
                grafana_dashboard = "1"
              }
            }
            data = {
              # extraObjects passa por tpl no chart Grafana. Escapar "{{"
              # preserva legendas Grafana como {{pod}} e {{phase}}.
              "task-manager-observabilidade.json" = replace(
                file("${path.module}/dashboards/task-manager-observabilidade.json"),
                "{{",
                "{{ \"{{\" }}",
              )
            }
          },
        ]
      }
    })
  ]
}

# Loki e Promtail instalados pelo chart pedido no enunciado. O Grafana do
# loki-stack fica desabilitado para evitar uma segunda instancia.
resource "helm_release" "loki_stack" {
  depends_on = [
    null_resource.deploy_app,
    helm_release.kube_prometheus_stack,
  ]

  name             = "loki"
  repository       = "https://grafana.github.io/helm-charts"
  chart            = "loki-stack"
  version          = var.loki_stack_chart_version
  namespace        = "monitoring"
  create_namespace = true

  atomic          = true
  cleanup_on_fail = true
  timeout         = 600
  wait            = true

  values = [file("${path.module}/helm/loki-stack-values.yaml")]

  set {
    name  = "promtail.enabled"
    value = "true"
  }

  set {
    name  = "grafana.enabled"
    value = "false"
  }

  # Correcao indicada pelo professor no chat da aula.
  set {
    name  = "loki.image.tag"
    value = "2.9.3"
  }
}

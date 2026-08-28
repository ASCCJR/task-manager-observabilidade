# Atividade Avaliativa — Terraform, k3d e Observabilidade

Esta pasta implementa o núcleo obrigatório da atividade:

- cluster Kubernetes local criado no k3d pelo Terraform;
- build e importação da imagem local `task-manager:local`;
- aplicação e PostgreSQL implantados pelos manifests de `../k8s/`;
- Prometheus e Grafana instalados com o chart `kube-prometheus-stack`;
- Loki e Promtail instalados com o chart `loki-stack`;
- dashboard `Task Manager - Observabilidade` provisionado automaticamente.

O resultado da execução já verificada está registrado em
[`VALIDACAO.md`](VALIDACAO.md).

O `loki-stack` está descontinuado pelo projeto Grafana, mas foi mantido e
fixado na versão `2.10.3` porque é o chart solicitado no enunciado. A imagem
do Loki está fixada em `2.9.3`, conforme a correção passada pelo professor.

## Arquitetura

```mermaid
flowchart LR
    TF[Terraform] --> K3D[Cluster k3d]
    TF --> IMG[Build e import da imagem]
    TF --> APP[Task Manager e PostgreSQL]
    TF --> HELM[Provider Helm]
    HELM --> PROM[Prometheus]
    HELM --> GRAF[Grafana]
    HELM --> LOKI[Loki]
    HELM --> PT[Promtail]
    PROM --> GRAF
    PT --> LOKI
    LOKI --> GRAF
    APP --> PROM
    APP --> PT
```

## Pré-requisitos

- Docker Desktop com integração WSL habilitada;
- Terraform 1.5 ou superior;
- k3d;
- kubectl;
- acesso à internet para baixar imagens e providers/charts Helm;
- pelo menos 6 GB de memória disponível para Docker Desktop.

Valide antes de começar:

```bash
docker version
terraform version
k3d version
kubectl version --client
```

Se `docker version` não conseguir acessar `/var/run/docker.sock`, habilite a
distribuição Ubuntu em **Docker Desktop > Settings > Resources > WSL
Integration** e reabra o terminal WSL.

O provider Terraform instala os charts diretamente; o executável `helm` é
útil para inspeção, mas não é obrigatório para o `terraform apply`.

## Provisionamento

Execute a partir desta pasta:

```bash
cd terraform
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

O processo:

1. cria ou reutiliza o cluster `devops-aula`, com um server e dois agents;
2. gera `terraform/kubeconfig`;
3. constrói e importa `task-manager:local` no k3d;
4. aplica os cinco manifests Kubernetes;
5. aguarda PostgreSQL e Task Manager ficarem disponíveis;
6. instala as duas releases Helm no namespace `monitoring`;
7. provisiona o dashboard e os datasources Prometheus e Loki.

## Bônus de CI/CD

O workflow `../.github/workflows/ci-cd.yml` reaproveita a proposta do Bloco 2
e corrige o fluxo de publicação para que build e push ocorram no mesmo job.
Ele executa:

1. PostgreSQL de serviço, build da aplicação e testes da API;
2. `terraform fmt`, `terraform init` e `terraform validate`;
3. build da imagem Docker em pull requests;
4. build e publicação no GitHub Container Registry em pushes para `main` ou
   `dev_aula`.

O workflow só será executado depois que os arquivos forem enviados para um
repositório GitHub. Nenhum push é realizado pelos comandos desta atividade.

## Acesso

### Task Manager

Abra <http://localhost:3000>.

```bash
curl http://localhost:3000/api/health
```

### Grafana

A porta `3001` é usada porque a aplicação já ocupa a porta `3000`:

```bash
kubectl --kubeconfig=./kubeconfig \
  port-forward service/monitoring-grafana 3001:80 -n monitoring
```

Em outro terminal, obtenha a senha:

```bash
kubectl --kubeconfig=./kubeconfig \
  get secret monitoring-grafana -n monitoring \
  -o jsonpath='{.data.admin-password}' | base64 --decode
echo
```

Abra <http://localhost:3001> e entre com usuário `admin`. O dashboard fica em
**Dashboards > Task Manager - Observabilidade**.

O dashboard contém:

- réplicas desejadas e disponíveis;
- quantidade de Pods prontos;
- reinícios dos containers;
- CPU e memória por Pod;
- fases dos Pods;
- logs do Task Manager consultados no Loki.

### Prometheus

```bash
kubectl --kubeconfig=./kubeconfig \
  port-forward service/monitoring-kube-prometheus-prometheus \
  9090:9090 -n monitoring
```

Abra <http://localhost:9090>.

## Validação para as evidências

```bash
terraform output
kubectl --kubeconfig=./kubeconfig get nodes -o wide
kubectl --kubeconfig=./kubeconfig get deployments,pods,services -o wide
kubectl --kubeconfig=./kubeconfig get pods -n monitoring
kubectl --kubeconfig=./kubeconfig get secrets -n monitoring -l owner=helm
kubectl --kubeconfig=./kubeconfig logs -n monitoring -l app=promtail --tail=30
```

Capturas recomendadas para o formulário:

1. `terraform apply` concluído e `terraform output`;
2. nodes do cluster k3d;
3. Task Manager aberto no navegador;
4. Pods do namespace `monitoring` em execução;
5. releases Helm instaladas;
6. dashboard com métricas preenchidas;
7. painel de logs retornando eventos do Task Manager.

## Limpeza

O comando abaixo remove o cluster k3d e, junto com ele, a aplicação e toda a
stack de observabilidade:

```bash
terraform destroy
```

Não execute a limpeza antes de produzir todas as capturas da entrega.

## Arquivos

```text
terraform/
├── dashboards/
│   └── task-manager-observabilidade.json
├── helm/
│   ├── kube-prometheus-stack-values.yaml
│   └── loki-stack-values.yaml
├── main.tf
├── outputs.tf
├── terraform.tfvars.example
├── variables.tf
└── versions.tf
```

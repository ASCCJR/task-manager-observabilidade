# Validação executada em 28/08/2026

Esta validação foi realizada no ambiente local WSL + Docker Desktop após o
provisionamento completo.

## Resultado do provisionamento

- `terraform apply`: 5 recursos adicionados, sem alterações ou destruições;
- correção do carregamento do dashboard: 1 release atualizada no lugar;
- plano final: `No changes. Your infrastructure matches the configuration.`;
- cluster `devops-aula`: 1/1 server, 2/2 agents e load balancer ativo;
- os três nodes estavam em estado `Ready` com Kubernetes `v1.35.5+k3s1`;
- deployment `task-manager`: 3/3 réplicas disponíveis e zero reinícios;
- endpoint `/api/health`: HTTP 200 e `status: ok`.

## Observabilidade

- releases Helm `monitoring` e `loki` instaladas no namespace `monitoring`;
- Grafana, Prometheus, Operator, kube-state-metrics, três node-exporters, Loki
  e três Promtails em estado `Running`, sem reinícios;
- consulta Prometheus
  `kube_deployment_status_replicas_available{namespace="default",deployment="task-manager"}`
  retornou `3`;
- API do Grafana confirmou os datasources Prometheus e Loki com status `OK`;
- API do Grafana confirmou o dashboard `Task Manager - Observabilidade`, UID
  `task-manager-observabilidade`, com oito painéis;
- Loki retornou logs `stdout` e `stderr` dos três Pods do Task Manager.

## Aplicação e CI/CD

- build Docker/Next.js concluído;
- suíte Jest executada contra a aplicação implantada: 1 suíte e 9 testes
  aprovados;
- workflow de bônus validado como YAML e composto por dois jobs;
- o workflow remoto não foi executado, pois nenhum commit ou push foi feito.

## Comandos para repetir a checagem

```bash
cd terraform
terraform plan
kubectl --kubeconfig=./kubeconfig get nodes -o wide
kubectl --kubeconfig=./kubeconfig get pods -n monitoring
kubectl --kubeconfig=./kubeconfig get secrets -n monitoring -l owner=helm
curl http://localhost:3000/api/health
```

Para a entrega, ainda é necessário capturar no navegador o Task Manager e o
dashboard Grafana, porque essas imagens devem refletir o ambiente aberto pelo
próprio aluno.

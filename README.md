# Task Manager

Gerenciador de Tarefas (Task Manager) com Next.js 14 e PostgreSQL.

> Esta cópia local também contém a atividade avaliativa de Kubernetes:
> manifests, Terraform, Helm e observabilidade. Esses arquivos ainda não fazem
> parte da branch original do professor.

## Demonstração

![Task Manager UI](https://via.placeholder.com/800x500?text=Task+Manager+UI)

## Funcionalidades

- **CRUD completo** de tarefas (Create, Read, Update, Delete)
- **Status das tarefas**: pendente, em-andamento, concluída
- **Prioridades**: baixa, média, alta
- **Dashboard**: estatísticas e filtros
- **API REST**: endpoints para integração
- **Health check**: endpoint para monitoramento

## Stack Tecnológica

- **Frontend**: Next.js 14 (App Router), Tailwind CSS
- **Backend**: Next.js API Routes
- **Banco de dados**: PostgreSQL 15
- **Containerização**: Docker, Docker Compose
- **Testes**: Jest

## Estrutura do Projeto

```
task-manager/
├── app/              # App Next.js (App Router)
│   ├── api/          # API Routes
│   ├── layout.js     # Layout raiz
│   ├── page.js       # Página principal (UI)
│   └── globals.css   # Estilos globais Tailwind
├── lib/              # Funções de banco de dados
│   ├── db.js         # Pool PostgreSQL
│   └── dbConfig.js   # Configuração de conexão
├── tests/            # Testes Jest para API
├── Dockerfile        # Build da imagem Docker
├── docker-compose.yml # Ambiente local com Docker Compose
├── next.config.js    # Config Next.js
├── tailwind.config.js # Config Tailwind CSS
└── package.json      # Dependências
```

## Instalação e Execução Local

### Pré-requisitos

- Docker e Docker Compose
- Node.js 20+ (opcional, para desenvolvimento local sem Docker)

### Com Docker Compose (Recomendado)

```bash
# Iniciar containers
docker compose up -d

# Acessar a aplicação
open http://localhost:3000

# Verificar health check
curl http://localhost:3000/api/health

# Se precisar resetar o banco de dados
docker compose down -v
docker compose up -d
```

### Desenvolvimento Local

```bash
# Instalar dependências
npm install

# Criar arquivo .env (baseado em .env.example)
cp .env.example .env

# Executar migrations e iniciar servidor
npm run dev
```

## API REST

### Endpoints

| Método | Endpoint | Descrição |
|--------|----------|-----------|
| GET | `/api/tasks` | Listar todas as tarefas |
| GET | `/api/tasks/:id` | Buscar tarefa por ID |
| POST | `/api/tasks` | Criar nova tarefa |
| PUT | `/api/tasks/:id` | Atualizar tarefa |
| DELETE | `/api/tasks/:id` | Deletar tarefa |
| GET | `/api/health` | Health check |

### Exemplo de Request

```bash
# Criar tarefa
curl -X POST http://localhost:3000/api/tasks \
  -H "Content-Type: application/json" \
  -d '{"title":"Minha tarefa","description":"Descrição","priority":"alta","status":"pendente"}'

# Listar tarefas
curl http://localhost:3000/api/tasks
```

## Testes

```bash
# Antes de rodar testes, iniciar o servidor
npm run dev &

# Rodar testes
npm test
```

> Nota: Os testes precisam que o servidor esteja rodando em `http://localhost:3000`

## Docker

### Build da Imagem

```bash
docker build -t task-manager .
```

### Executar com Docker

```bash
docker run -p 3000:3000 task-manager
```

## Atividade Kubernetes, Terraform e Observabilidade

Os manifests da aplicação estão em `k8s/`. A implementação completa da
atividade — cluster k3d, deploy, Prometheus, Grafana, Loki, Promtail e dashboard
— está documentada em [`terraform/README.md`](terraform/README.md).

O bônus de CI/CD está em [`.github/workflows/ci-cd.yml`](.github/workflows/ci-cd.yml):
ele executa os testes com PostgreSQL, compila a aplicação, valida o Terraform,
constrói a imagem Docker e a publica no GHCR quando há `push`.

Resumo da execução:

```bash
cd terraform
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

## Branches

- **main do professor**: aplicação Next.js + API + Docker.
- **cópia local atual**: aplicação + manifests Kubernetes + atividade
  Terraform/Helm/observabilidade.

## Licença

MIT

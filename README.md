<p align="center">
  <img src="docs/canivete.svg" width="100%" alt="Um canivete suíço com uma ferramenta para cada infra: chave no Valkey, saca-rolhas no Kafka, cenoura no RabbitMQ, lupa no OpenSearch, relógio no Temporal, cadeado no Keycloak e âncora no Argo CD">
</p>

<p align="center">
  <b>20 infras de desenvolvimento, cada uma na sua pasta, prontas com um <code>make up</code>.</b><br>
  Bancos, cache, filas, S3, busca, Kubernetes e observabilidade rodando na tua máquina, só em <code>localhost</code>.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/infras-20-c084fc" alt="20 infras">
  <img src="https://img.shields.io/badge/comandos-400%2B-fbbf24" alt="mais de 400 comandos">
  <img src="https://img.shields.io/badge/macOS-Colima-60a5fa" alt="macOS com Colima">
  <img src="https://img.shields.io/badge/licen%C3%A7a-MIT-34d399" alt="licença MIT">
</p>

---

## O que tem de bom

- **Um comando e pronto.** O `make up` sobe, espera o healthcheck passar e já mostra a URL, o usuário e a senha.
- **Liga quantas quiser.** As portas não se repetem, então dá para rodar as 20 juntas.
- **Nada aberto para a rede.** Todas as portas ficam presas em `127.0.0.1`.
- **Os dados ficam.** Tudo usa volumes: o `down` desliga e o `clean` apaga, mas só depois de perguntar.
- **Mais de 400 atalhos.** Abrir o `psql`, criar um tópico, fazer backup, gerar um token no Keycloak, publicar um app no Argo CD...
- **Painel ao vivo.** O `make stats` mostra o estado, a CPU e a memória de tudo, atualizando sozinho.

## Começo rápido

```sh
git clone https://github.com/Jeffersonmf/infras-basics.git
cd infras-basics

make docker                    # liga o Colima (macOS)
make up S="postgres redis"     # sobe só o que precisa
make info S="postgres redis"   # mostra como conectar
make stats                     # painel ao vivo (q sai)
make down                      # desliga tudo, os dados ficam
```

Cada pasta também funciona sozinha, com os comandos daquela infra:

```sh
cd kafka
make                                    # lista os comandos desta pasta
make up
make create-topic TOPIC=pedidos PARTITIONS=3
make produce TOPIC=pedidos              # uma mensagem por linha, Ctrl+D sai
make consume TOPIC=pedidos
```

## Requisitos

- Docker com o Compose v2 (o comando `docker compose`)
- `make` (o que já vem no macOS serve)
- No macOS, o [Colima](https://github.com/abiosoft/colima). O `make docker` liga ele com Rosetta 2 e virtiofs.

As 20 juntas usam cerca de 7 GB de memória. Na primeira vez, crie a VM do Colima com folga:

```sh
colima start --cpu 6 --memory 12 --vm-type vz --vz-rosetta --mount-type virtiofs
```

Depois disso, o `make docker` religa com a mesma configuração.

> Tudo foi feito e testado no macOS com Colima. No Linux, com o Docker instalado, deve funcionar do mesmo jeito: é só pular o `make docker`.

## As infras

Cada nome abre a pasta da infra. Usuário e senha valem até tu trocares no `.env` (veja [Configuração](#configuração)).

### Bancos de dados

| Infra | Portas | Acesso padrão | Alguns atalhos |
|---|---|---|---|
| [**postgres**](postgres) 18 | `5432` | `postgres` / `postgres`, banco `app` | `psql` `create-db` `backup` `restore` |
| [**cockroachdb**](cockroachdb) 26.2 | `26257` · console `8083` (`make ui`) | `root`, sem senha | `sql` `create-db` `backup` `restore` |
| [**mongodb**](mongodb) 8.0 | `27017` | `mongo` / `mongo` | `mongosh` `collections` `backup` `restore` |
| [**scylladb**](scylladb) 2026.1 | `9042` | sem senha | `cqlsh` `create-keyspace` `nodetool` |
| [**dynamodb**](dynamodb) Local | `8000` | qualquer credencial e região | `create-table` `put` `scan` `aws` |
| [**clickhouse**](clickhouse) 26.8 | `8123` HTTP · `9002` nativo | `clickhouse` / gerada no `.env` | `client` `sql` `import-csv` |

### Cache

| Infra | Portas | Acesso padrão | Alguns atalhos |
|---|---|---|---|
| [**redis**](redis) 8.6 | `6379` | senha `redis` | `cli` `keys` `bigkeys` `monitor` |
| [**valkey**](valkey) 9.2 | `6380` | senha `valkey` | os mesmos do Redis |

### Mensageria e streaming

| Infra | Portas | Acesso padrão | Alguns atalhos |
|---|---|---|---|
| [**kafka**](kafka) 4.4 (KRaft) | `9092` · Kafka UI `8082` (`make ui`) | sem senha | `create-topic` `produce` `consume` `lag` |
| [**nats**](nats) 2.15 + JetStream | `4222` · monitor `8222` | sem senha | `pub` `sub` `create-stream` |
| [**rabbitmq**](rabbitmq) 4.4 | `5672` · console `15672` | `rabbit` / `rabbit` | `create-queue` `publish` `peek` `purge` |
| [**debezium**](debezium) 3.7 | API do Connect `8085` | sem senha | `connect` `connectors` `errors` `disconnect` |

O Debezium leva cada mudança das tabelas do Postgres para um tópico do Kafka:

```sh
make up S=debezium                                    # sobe o Kafka e o Postgres junto
make -C debezium connect TABLES=public.pedidos DB=app
make -C kafka consume TOPIC=app.public.pedidos
```

### Objetos e busca

| Infra | Portas | Acesso padrão | Alguns atalhos |
|---|---|---|---|
| [**minio**](minio) (S3) | `9000` API · `9001` console | `minio` / gerada no `.env` | `create-bucket` `put` `get` `public` |
| [**opensearch**](opensearch) 3.10 | `9200` · Dashboards `5601` (`make ui`) | sem senha | `create-index` `put` `search` |

> As imagens oficiais do MinIO saíram do Docker Hub. Aqui roda o [Silo](https://hub.docker.com/r/pgsty/silo), um fork mantido pela comunidade, com a mesma API e as mesmas variáveis.

### Plataforma

| Infra | Portas | Acesso padrão | Alguns atalhos |
|---|---|---|---|
| [**temporal**](temporal) | `7233` gRPC · console `8233` | sem senha | `start` `workflows` `show` `terminate` |
| [**keycloak**](keycloak) 26.8 | `8084` | `admin` / `admin` | `create-realm` `create-user` `token` |
| [**observability**](observability) | Grafana `3000` · Prometheus `9090` · OTLP `4317` `4318` | Grafana sem login | `query` `targets` `test-trace` |
| [**backstage**](backstage) 1.55 | `7007` | entra como Guest | `entities` |
| [**k3s**](k3s) 1.36 | API `6443` · ingress `8081` `8443` | `k3s/kubeconfig` | `k` `apply` `load-image` |
| [**argocd**](argocd) 3.6 | `http://argocd.localhost:8081` | `admin` / `make password` | `create-app` `sync` `drop-app` |

- **observability** junta Grafana, Prometheus, Loki, Tempo e o OpenTelemetry Collector num container só. Para coletar as métricas de um app teu, edite `observability/scrape/apps.yml` e rode `make reload`.
- **argocd** roda dentro do k3s, então o `make up S=argocd` sobe o cluster antes.

A porta `8080` fica livre de propósito, para o teu próprio app.

## Comandos de cada pasta

Rode `make` dentro de qualquer pasta para ver a lista completa. Quase todas têm estes:

| Comando | O que faz |
|---|---|
| `make up` | Sobe, espera ficar pronto e mostra como conectar |
| `make down` | Desliga e remove o container (os dados ficam) |
| `make stop` | Só pausa, sem remover |
| `make restart` | Reinicia e espera ficar pronto |
| `make update` | Baixa a imagem de novo e recria o container |
| `make status` | Mostra se está rodando e saudável |
| `make logs` | Acompanha os logs (Ctrl+C sai) |
| `make stats` | Mostra o uso de CPU e memória |
| `make shell` | Abre um terminal dentro do container |
| `make info` | Mostra a URL, o usuário e a senha em uso |
| `make ui` | Abre o console no navegador, quando a infra tem um (no MinIO é `make console`) |
| `make clean` | Desliga e **apaga todos os dados** |

Tudo o que apaga alguma coisa (`clean`, `drop-db`, `delete-topic`, `flush`...) pergunta antes. Em scripts, passe `FORCE=1` para pular a pergunta.

## Várias infras de uma vez

Na raiz, o `S` escolhe as infras, e `S=all` pega todas:

| Comando | O que faz |
|---|---|
| `make up S="postgres kafka"` | Sobe as escolhidas e o que elas precisam |
| `make down` | Desliga todas (ou só as do `S`), os dados ficam |
| `make restart S="..."` | Reinicia as escolhidas |
| `make info S="..."` | Mostra como conectar em cada uma |
| `make status` | Mostra o que está rodando |
| `make stats` | Abre o painel ao vivo |
| `make clean S="..."` | Desliga e **apaga** os dados das escolhidas |

## Painel ao vivo

O `make stats` (ou `./stats.sh`) mostra todas as infras numa tela que se atualiza sozinha:

```text
INFRAS   19 ok de 19 containers   11:09:34

  CPU      ██░░░░░░░░░░░░░░░░░░░░░░░░░░░░    5%  de 6 nucleos
  Memoria  █████████████████░░░░░░░░░░░░░   57%  6.6 GB de 11.7 GB

  INFRA                  ESTADO        CPU              MEMORIA               NO AR
  k3s                    ok           4.9%  █░░░░░░░░░   1.2 GB  ██████████     18h
  opensearch             ok           0.4%  ░░░░░░░░░░   958 MB  ████████░░     18h
  observability          ok           4.7%  █░░░░░░░░░   766 MB  ██████░░░░     18h
  keycloak               ok           1.0%  █░░░░░░░░░   595 MB  █████░░░░░     18h
```

As teclas `m`, `c` e `n` ordenam por memória, CPU e nome, e `q` sai. O `./stats.sh --once` mostra uma vez só, bom para scripts.

## Configuração

Cada pasta lê um `.env` (ou as variáveis de ambiente) com portas, usuários e senhas. As variáveis aceitas estão no topo de cada `docker-compose.yml`. Por exemplo:

```sh
echo "POSTGRES_PORT=15432" >> postgres/.env
make -C postgres up        # recria o container com a nova porta, sem perder os dados
```

O `.env` fica fora do git. O ClickHouse e o MinIO criam uma senha aleatória nele no primeiro `make up`. Para ver, rode `make info S="clickhouse minio"`.

## Segurança

Isto é para desenvolvimento local. Tudo foi pensado para ficar dentro da tua máquina:

- As portas ficam presas em `127.0.0.1`, então ninguém na tua rede alcança os serviços.
- As senhas padrão (Postgres, Redis, RabbitMQ, Keycloak...) são públicas, porque estão neste repositório. Antes de abrir qualquer porta para a rede, troque a senha no `.env`.
- O ClickHouse e o MinIO usam senha aleatória porque aceitam pedidos de qualquer página aberta no navegador.
- O console do CockroachDB aceita SQL sem senha. Por isso ele só abre com `make ui` e fecha com `make ui-off`.

## Estrutura

```text
infras-basics/
├── Makefile             comandos para várias infras de uma vez
├── stats.sh             painel ao vivo
├── postgres/
│   ├── docker-compose.yml
│   └── Makefile         helpers da infra (rode `make` para ver)
├── kafka/ ... argocd/   uma pasta por infra, todas no mesmo formato
└── docs/canivete.svg    o canivete lá de cima
```

## Licença

[MIT](LICENSE)

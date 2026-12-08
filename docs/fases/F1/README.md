# F1 — market-data-service + MCP server

Status: em andamento (início em 2026-12-08) · Tag: `v0.1.0` ao concluir

## Objetivo

Um serviço Spring Boot que guarda a watchlist, busca cotações, estatísticas e fundamentos na bolsai, grava um snapshot diário e expõe tudo como MCP server somente leitura, rodando no VPS na rede interna do Docker.

## Escopo

- Dentro:
  - App `apps/market-data-mcp`: Java 25, Spring Boot e Spring AI MCP Server (Streamable HTTP), no IntelliJ
  - Postgres com pgvector entrando no Compose (já preparado para a F3), schema `market` versionado com Flyway
  - Watchlist e carteira fictícia, alteradas por endpoint REST administrativo, fora do alcance do agente
  - Porta `MarketDataProvider` com o adaptador da bolsai ([ADR-007](../../adr/ADR-007-provedor-cotacoes-bolsai.md)): normalização de unidades e datas, cache, timeout e retry
  - Job diário de snapshot (cotação + estatísticas) de cada ativo da watchlist
  - Tools MCP somente leitura (abaixo)
  - Testes unitários, de integração com Testcontainers e do adaptador com respostas gravadas
  - CI do app (build e testes) como novo check obrigatório
- Fora:
  - Histórico retroativo, dividendos e macro (Pro da bolsai; reavaliar na F2/F3)
  - Agente (F2) e RAG (F3)
  - Deploy automático (F5): o deploy da F1 é pelo `deploy.sh`

## Decisões

- [ADR-007](../../adr/ADR-007-provedor-cotacoes-bolsai.md): bolsai gratuito atrás da porta `MarketDataProvider`; histórico próprio via snapshot diário
- Em aberto, decidir no primeiro PR de código:
  - [x] Maven (2026-12-08): mesmo padrão usado no trabalho
  - [ ] Versões de Spring Boot e Spring AI: as estáveis mais recentes que o Spring Initializr aceitar juntas, com Java 25, fixadas no `pom.xml`
  - [ ] Horário do snapshot (sugestão: 07:00 de Brasília, depois da atualização da bolsai por volta da meia-noite)

## Tools MCP

Todos somente leitura. Valores monetários em reais, percentuais explícitos (`*_pct`) e datas sempre presentes.

| Tool | Entrada | Saída | Fonte |
| --- | --- | --- | --- |
| `list_watchlist` | nenhuma | Tickers da watchlist, com nome e setor | Postgres |
| `get_quote` | `ticker` | Último pregão: `trade_date`, OHLC, volume, valor negociado | bolsai `/quote` (com cache) |
| `get_risk_stats` | `ticker` | Variação, 52 semanas, retorno no ano, volatilidade, beta, drawdown, com `trade_date` | bolsai `/stats` (com cache) |
| `get_fundamentals` | `ticker` | Indicadores e valores contábeis normalizados para reais, com `reference_date` | bolsai `/fundamentals` (com cache) |
| `get_history` | `ticker`, `start`, `end` | Snapshots diários gravados pelo Radar | Postgres |

## Arquitetura da fase

```mermaid
flowchart LR
    client([Cliente MCP<br/>Inspector · Claude Code]) -- Streamable HTTP --> mcp
    subgraph app [market-data-mcp]
        mcp[Tools MCP] --> svc[Serviços de domínio]
        admin[REST admin<br/>watchlist] --> svc
        job[Job diário<br/>snapshot] --> svc
        svc --> port{{MarketDataProvider}}
        port --> bolsai[Adaptador bolsai]
    end
    svc --> pg[(Postgres<br/>schema market)]
    bolsai --> api[api.usebolsai.com]
```

No Compose, `market-data-mcp` e `postgres` ficam só na rede `internal` (sem `ports:`); o `market-data-mcp` também acessa a internet para chamar a bolsai.

## Plano de PRs

| # | Branch | Entrega |
| --- | --- | --- |
| 1 | `docs/f1-adr-007` | ADR-007 e este README |
| 2 | `feat/f1-scaffold` | Projeto Spring Boot, health check, Dockerfile, job de CI do app, serviços `market-data-mcp` e `postgres` no Compose |
| 3 | `feat/f1-watchlist` | Schema `market` com Flyway, watchlist, REST admin, testes com Testcontainers |
| 4 | `feat/f1-bolsai-adapter` | Porta `MarketDataProvider`, adaptador bolsai com normalização, cache, timeout e retry; testes com respostas gravadas |
| 5 | `feat/f1-snapshot` | Job diário de snapshot e consulta de histórico |
| 6 | `feat/f1-mcp-tools` | Os cinco tools MCP com descrições e schemas; teste com MCP Inspector |
| 7 | `feat/f1-deploy` | Deploy no VPS, `.env` com `BOLSAI_API_KEY`, verificação e fechamento da fase |

## Como rodar localmente

A preencher no PR 2.

## Como testar

A preencher a partir do PR 2. Inclui: testes automatizados, MCP Inspector apontando para o serviço local e Claude Code conectado ao MCP local.

## Deploy

A preencher no PR 7.

## Critério de pronto

- [ ] Os cinco tools listados e chamados pelo MCP Inspector
- [ ] Claude Code conectado ao `market-data-mcp` respondendo "como está minha watchlist?" só com os tools
- [ ] Snapshot diário gravando no VPS por pelo menos 3 pregões seguidos
- [ ] `market-data-mcp` e `postgres` rodando no VPS sem porta publicada
- [ ] CI do app verde e exigido no ruleset
- [ ] Tag `v0.1.0`

## Métricas

Requisições por dia à bolsai (limite: 200), latência dos tools e taxa de acerto do cache. A preencher.

## Lições aprendidas

A preencher ao fechar a fase.

## Próximos passos

F2: agente mínimo consumindo estes tools.

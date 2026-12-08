# Radar Agent

Agente de inteligência de mercado: pesquisa notícias, cruza com dados de mercado de um backend próprio via **MCP** e com o próprio histórico via **RAG**, e publica relatórios e uma newsletter em [radar.jandetech.com](https://radar.jandetech.com).

É também um laboratório pessoal para treinar a construção de agentes de IA do zero ao deploy antes de levar os padrões para o ambiente corporativo.

> Conteúdo informativo. O Radar não faz recomendação de investimento (ver [ADR-006](docs/adr/ADR-006-conteudo-informativo.md)).

## Status

| Fase | Tema | Status |
| --- | --- | --- |
| F0 | Fundação: repositório, ADRs, Compose, CI básico | Concluída |
| F1 | market-data-service + MCP server (Spring AI) | Em andamento |
| F2 | Agente mínimo (Claude Agent SDK) | Planejada |
| F3 | RAG (pgvector + knowledge-mcp) | Planejada |
| F4 | Relatórios, portal e newsletter | Planejada |
| F5 | CI/CD, deploy e operação | Planejada |
| F6 | Evals, guardrails e observabilidade | Planejada |
| F7 | Ponte para o corporativo | Planejada |

Plano completo e vivo: [docs/plano/plano.md](docs/plano/plano.md).

## Arquitetura

```text
Você ──HTTPS──> Caddy ──> portal (Next.js) ──job──> agent (Python, Claude Agent SDK)
                                                       │ MCP            │ MCP
                                                       v                v
                                              market-data-mcp     knowledge-mcp
                                              (Java, Spring AI)   (Python, RAG)
                                                       └──────┬─────────┘
                                                     Postgres + pgvector
```

Tudo roda num VPS com Docker Compose; só o Caddy é exposto à internet.

## Estrutura

```text
apps/            serviços (market-data-mcp, knowledge-mcp, agent, portal)
contracts/       schemas JSON do relatório e dos jobs
evals/           golden set, rubricas e runner de evals
infra/           compose, Caddy e scripts de deploy
docs/adr/        decisões de arquitetura
docs/fases/      documentação de cada fase (F0 … F7)
docs/runbooks/   operação do VPS e procedimentos
docs/plano/      versões do plano de desenvolvimento
```

## Rodar localmente

Pré-requisito: Docker Desktop.

```bash
cd infra/compose
cp .env.example .env    # ajuste RADAR_DOMAIN=localhost para teste local
docker compose up -d
```

## Forma de trabalho

- `main` protegida: tudo entra por PR, com squash merge
- Branches curtas: `feat/f1-...`, `fix/...`, `docs/...`
- [Conventional Commits](https://www.conventionalcommits.org/pt-br/)
- Cada fase tem seu `docs/fases/FX/README.md`; decisões viram ADR

## Licença

[MIT](LICENSE)

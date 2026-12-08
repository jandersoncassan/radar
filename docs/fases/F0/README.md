# F0 — Fundação

Status: concluída em 2026-11-30 · Tag: nenhuma (a F1 gera `v0.1.0`)

## Objetivo

Repositório, decisões e esteira mínima prontos, com o Caddy do repositório servindo `https://radar.jandetech.com`.

## Escopo

- Dentro:
  - Repositório público com ruleset na `main`, secret scanning e push protection
  - Esqueleto do monorepo, `.gitignore`, `.gitattributes`, `.editorconfig`, `CLAUDE.md`, template de PR
  - ADR-001 a ADR-006
  - `infra/compose/docker-compose.yml` com o Caddy e página provisória
  - CI inicial: lint de Markdown e YAML, validação do Compose e do Caddyfile
  - Deploy manual documentado e runbook do VPS
- Fora:
  - Qualquer app (começa na F1)
  - Deploy automático (F5)

## Decisões

- [ADR-001](../../adr/ADR-001-monorepo.md) Monorepo
- [ADR-002](../../adr/ADR-002-agente-acessa-dados-por-mcp.md) Agente acessa dados só por MCP
- [ADR-003](../../adr/ADR-003-postgres-pgvector-banco-unico.md) Postgres + pgvector
- [ADR-004](../../adr/ADR-004-compose-em-vps-unico.md) Compose num único VPS
- [ADR-005](../../adr/ADR-005-agente-python-claude-agent-sdk.md) Agente em Python com Claude Agent SDK
- [ADR-006](../../adr/ADR-006-conteudo-informativo.md) Conteúdo informativo

## Arquitetura da fase

Só o Caddy, servindo uma página estática em `infra/caddy/site`, com TLS automático. As redes `edge` (Caddy) e `internal` (serviços futuros) já existem no Compose.

## Como rodar localmente

```bash
cd infra/compose
cp .env.example .env
# no .env: RADAR_DOMAIN=localhost
docker compose up -d
```

Abra `https://localhost` (o Caddy usa um certificado local; o navegador vai avisar).

## Como testar

- CI do PR verde (lint e validações)
- `docker compose ps` mostra `radar-caddy` como `healthy`
- `https://radar.jandetech.com` mostra a página "Radar Agent · em construção"

## Deploy

Primeira vez, no VPS como `jande`:

```bash
git clone https://github.com/jandersoncassan/radar.git ~/radar
cd ~/radar/infra/compose
cp .env.example .env && nano .env    # ACME_EMAIL real
docker compose up -d
```

Próximas vezes: `~/radar/infra/scripts/deploy.sh`.

## Critério de pronto

- [x] Primeiro PR aberto, revisado e mergeado na `main` protegida (PR #1, 2026-11-30)
- [x] `https://radar.jandetech.com` servido pelo Compose do repositório (2026-11-30)
- [x] Push com um token real de teste bloqueado pelo push protection (2026-11-30)
- [x] Este README fechado com lições aprendidas

## Métricas

Não se aplica nesta fase.

## Lições aprendidas

### O que funcionou bem

- Proteção de branch com rulesets do GitHub: PR obrigatório, bloqueio de force push e check de CI obrigatório transformam boas práticas em regra, não em disciplina. Foi o ponto alto da fase.
- Push direto na `main` recusado (`push declined due to repository rule violations`): o teste prova a regra em segundos.
- A trava `${VAR:?mensagem}` no Compose impediu subir o Caddy sem `.env`, com erro claro em vez de um serviço quebrado.
- Teste de ponta a ponta com um Caddy temporário antes do repositório validou firewall, DNS e certificado de uma vez.

### Armadilhas encontradas

- Ruleset criado sem branch alvo não se aplica a nada (aviso "does not target any resources"); é preciso incluir o default branch.
- O check obrigatório só aparece para seleção depois que o CI roda pela primeira vez; por isso ele entra no ruleset depois do primeiro PR.
- O firewall do painel veio com uma regra `Accept · TCP · Any · Any` que anulava o Drop final.
- O Docker contorna o `ufw`; o filtro tem que ficar no firewall do provedor.
- `dpkg-reconfigure unattended-upgrades` não gravou a linha que instala as atualizações; conferir o arquivo sempre.
- No Windows, o bit de executável não é registrado sozinho: `git update-index --chmod=+x`. Fins de linha ficam garantidos pelo `.gitattributes`.

### Para levar ao corporativo

- Rulesets com check obrigatório e template de PR com checklist de segurança como padrão de todo repositório novo.
- ADRs desde o primeiro dia, curtos e com alternativas consideradas.
- Runbook escrito durante a execução, não depois.

## Próximos passos

F1: `market-data-mcp` em Spring AI. Decidir antes o provedor de cotações da B3.

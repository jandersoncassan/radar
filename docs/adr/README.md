# Architecture Decision Records

Decisões de arquitetura do Radar Agent. Um ADR registra **uma** decisão: o contexto, o que foi decidido e as consequências. Não se edita um ADR aceito; se a decisão mudar, cria-se um novo ADR que o substitui.

| ADR | Decisão | Status |
| --- | --- | --- |
| [ADR-001](ADR-001-monorepo.md) | Monorepo único para todos os serviços | Aceito |
| [ADR-002](ADR-002-agente-acessa-dados-por-mcp.md) | O agente só acessa dados por MCP | Aceito |
| [ADR-003](ADR-003-postgres-pgvector-banco-unico.md) | Postgres com pgvector como banco único | Aceito |
| [ADR-004](ADR-004-compose-em-vps-unico.md) | Docker Compose num único VPS; só o Caddy exposto | Aceito |
| [ADR-005](ADR-005-agente-python-claude-agent-sdk.md) | Agente em Python com o Claude Agent SDK | Aceito |
| [ADR-006](ADR-006-conteudo-informativo.md) | Conteúdo informativo, sem recomendação de investimento | Aceito |
| [ADR-007](ADR-007-provedor-cotacoes-bolsai.md) | Provedor de dados de mercado: bolsai gratuito atrás de uma porta | Aceito |

Novo ADR: copie [o template](ADR-000-template.md) com o próximo número.

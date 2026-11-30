# ADR-001: Monorepo único para todos os serviços

- **Status**: Aceito
- **Data**: 2026-11-30
- **Fase**: F0

## Contexto

O Radar tem quatro apps (market-data-mcp, knowledge-mcp, agent, portal), contratos compartilhados, evals, infraestrutura e documentação. O desenvolvimento é feito por uma pessoa, com o Claude Code como par, e o objetivo inclui aprender um fluxo de PR e CI/CD completo.

## Decisão

Um único repositório `radar` com `apps/`, `contracts/`, `evals/`, `infra/` e `docs/`. Cada app tem build, testes e imagem próprios; o CI usa filtros de caminho para rodar só o que mudou.

## Consequências

- Positivas: uma mudança que atravessa apps (ex.: contrato do relatório) entra num único PR; o Claude Code enxerga o sistema inteiro; uma só configuração de proteção de branch e segredos.
- Negativas e riscos: o CI precisa de filtros de caminho para não rodar tudo sempre; a história do Git mistura apps.
- Obrigatório: workflows por app com `paths:`; nada de dependência de código entre apps fora de `contracts/`.

## Alternativas consideradas

- Um repositório por app: mais isolamento, mas multiplica configuração e torna mudanças transversais lentas para uma pessoa só.

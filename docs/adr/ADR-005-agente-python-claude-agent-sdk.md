# ADR-005: Agente em Python com o Claude Agent SDK

- **Status**: Aceito
- **Data**: 2026-11-30
- **Fase**: F0

## Contexto

O agente orquestra tools MCP, busca na web, gera saída estruturada e precisa de limites de custo e de turnos. O ecossistema de IA (SDKs, avaliação, RAG) é mais maduro em Python.

## Decisão

O app `agent` é escrito em Python 3.13 com o Claude Agent SDK, consumindo os MCP servers e o web search da API da Anthropic. O modelo é configurável (Sonnet como padrão, Haiku para tarefas simples).

## Consequências

- Positivas: mesmo motor do Claude Code, com suporte nativo a MCP, ferramentas e subagentes; ecossistema Python para evals e RAG.
- Negativas e riscos: stack mista (Java e Python) a manter; dependência de um fornecedor de modelo.
- Obrigatório: modelo e limites em configuração, não no código; prompts versionados em arquivo; registro de custo por execução.

## Alternativas consideradas

- Spring AI também no agente: stack única em Java, mas menos ferramentas para avaliação e RAG e menos alinhado ao Claude Code.
- Frameworks de orquestração genéricos (ex.: LangGraph): mais abstração do que o necessário para um agente único.

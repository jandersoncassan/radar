# ADR-002: O agente só acessa dados por MCP

- **Status**: Aceito
- **Data**: 2026-11-30
- **Fase**: F0

## Contexto

O agente precisa de dados de mercado (watchlist, cotações, indicadores) e de memória (relatórios e documentos). O padrão que se quer levar ao corporativo é expor sistemas existentes, em especial Java, a agentes de forma controlada e auditável.

## Decisão

O agente acessa dados exclusivamente por MCP servers (`market-data-mcp` e `knowledge-mcp`), via transporte Streamable HTTP na rede interna do Docker. Os tools expostos ao agente são somente leitura.

## Consequências

- Positivas: fronteira clara entre raciocínio (agente) e dados (servidores); cada servidor é testável sozinho (MCP Inspector, Claude Code); o mesmo servidor serve outros clientes MCP; o padrão se transfere direto para o piloto corporativo.
- Negativas e riscos: uma camada a mais de rede e de contrato; o desenho de cada tool (nome, descrição, schema) passa a afetar a qualidade do agente.
- Obrigatório: nenhum acesso direto do agente ao banco de outro contexto; operações de escrita ficam fora dos tools do agente (endpoints administrativos próprios).

## Alternativas consideradas

- Tools implementados dentro do próprio agente (chamadas HTTP/SQL diretas): mais simples no início, mas acopla agente e dados e não treina o padrão MCP.

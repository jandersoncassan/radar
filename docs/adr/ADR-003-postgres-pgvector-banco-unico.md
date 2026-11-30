# ADR-003: Postgres com pgvector como banco único

- **Status**: Aceito
- **Data**: 2026-11-30
- **Fase**: F0

## Contexto

O Radar precisa de dados relacionais (watchlist, cotações, relatórios, fila de jobs) e de busca vetorial para o RAG. Tudo roda num VPS de 2 vCPU e 8 GB de RAM.

## Decisão

Um único Postgres com a extensão pgvector, com um schema por contexto: `market`, `knowledge`, `reports` e `jobs`. Cada serviço usa um usuário de banco com acesso apenas ao seu schema.

## Consequências

- Positivas: um só serviço de dados para operar, monitorar e fazer backup; busca híbrida (vetor + texto) no mesmo banco; cabe no VPS.
- Negativas e riscos: um ponto único de falha; isolamento entre contextos depende de schemas e permissões, não de bancos separados.
- Obrigatório: migrações versionadas por serviço; usuários de banco por schema; backup diário com restore testado (F5).

## Alternativas consideradas

- Banco vetorial dedicado (Qdrant, Weaviate): mais recursos de busca, mas mais um serviço e mais memória no VPS.
- Um banco por serviço: isolamento maior, custo operacional maior para uma pessoa.

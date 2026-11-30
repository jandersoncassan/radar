# ADR-006: Conteúdo informativo, sem recomendação de investimento

- **Status**: Aceito
- **Data**: 2026-11-30
- **Fase**: F0

## Contexto

O Radar analisa ativos e notícias do mercado financeiro. Recomendar compra ou venda tem implicações regulatórias e de responsabilidade, e não é o objetivo do projeto.

## Decisão

Toda saída do Radar é informativa: descreve fatos, dados e análises com fontes citadas, sem recomendar compra, venda ou alocação. Todo relatório traz um aviso nesse sentido.

## Consequências

- Positivas: escopo seguro; exercita guardrails de conteúdo, útil para o corporativo.
- Negativas e riscos: o modelo pode escorregar para linguagem de recomendação; precisa ser verificado.
- Obrigatório: instrução no prompt do agente; aviso fixo no relatório; critério na rubrica de evals (F6) que reprova saídas com recomendação.

## Alternativas consideradas

- Permitir sugestões com aviso legal: não traz ganho de aprendizado e aumenta o risco.

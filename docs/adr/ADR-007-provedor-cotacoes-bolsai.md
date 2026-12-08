# ADR-007: Provedor de dados de mercado — bolsai (plano gratuito) atrás de uma porta

- **Status**: Aceito
- **Data**: 2026-12-08
- **Fase**: F1

## Contexto

O `market-data-mcp` precisa de cotações, estatísticas e fundamentos de ações da B3. A B3 não oferece API pública gratuita de cotações; as opções são provedores terceiros. O Radar gera relatórios semanais de uma watchlist pequena (até cerca de 20 ativos), então dados de fim de dia bastam.

Teste do plano gratuito da bolsai em 2026-12-08 (`https://api.usebolsai.com/api/v1`, chave no header `X-API-Key`):

| Endpoint | Resultado no gratuito | Conteúdo |
| --- | --- | --- |
| `GET /stocks/{ticker}/quote` | Liberado | `trade_date`, abertura, máxima, mínima, fechamento, volume, valor negociado, número de negócios |
| `GET /stocks/{ticker}/stats` | Liberado | Variação diária, mínima e máxima de 52 semanas, volume médio, retorno no ano, volatilidade 1 ano, beta 1 ano contra o Ibovespa, drawdown máximo 1 ano |
| `GET /fundamentals/{ticker}` | Liberado | 27+ indicadores e valores contábeis do último ITR/DFP, com `reference_date` |
| `GET /stocks/{ticker}/history` | Bloqueado (Pro) | Histórico de preços |
| `GET /dividends/{ticker}` | Bloqueado (Pro) | Dividendos |
| `GET /macro/{serie}` | Bloqueado (Pro) | SELIC, IPCA, CDI, câmbio, Focus |

Particularidades dos dados:

- Valores contábeis dos fundamentos (`net_income`, `equity`, `ebitda` etc.) vêm em **milhares de reais**, padrão da CVM; `market_cap` e preços vêm em **reais**.
- Percentuais vêm multiplicados por 100 (`roe: 27.82` = 27,82%).
- Fundamentos têm a data do balanço (`reference_date`); cotação e estatísticas têm a data do pregão (`trade_date`).
- Preços são atualizados uma vez por dia, após o fechamento, por volta da meia-noite (horário de Brasília).

## Decisão

1. A bolsai, no plano gratuito, é o provedor de dados de mercado da F1.
2. O provedor fica atrás de uma porta `MarketDataProvider` no `market-data-mcp`; a bolsai é o primeiro adaptador (`BolsaiMarketDataProvider`). Nenhuma outra parte do código conhece a API da bolsai.
3. O adaptador **normaliza** os dados antes de qualquer uso: valores monetários em reais, percentuais com unidade explícita, e as datas `trade_date` e `reference_date` sempre separadas.
4. Como o histórico é Pro, o Radar **constrói o próprio histórico**: um job diário grava um snapshot (cotação e estatísticas) de cada ativo da watchlist no schema `market` do Postgres, a partir do início da F1.
5. A chave fica em `BOLSAI_API_KEY`, no `.env` do VPS e nos secrets do GitHub quando necessário; nunca no repositório.

## Consequências

- Positivas: custo zero; volatilidade, beta e drawdown já vêm prontos (não precisamos calcular); fundamentos no gratuito enriquecem a análise; a porta permite trocar ou somar provedores sem tocar nos tools MCP.
- Negativas e riscos: sem histórico retroativo, médias móveis e séries só ficam disponíveis depois de acumular pregões; dividendos e macro ficam fora da F1; dependência de um serviço novo e pequeno.
- Orçamento de chamadas: até 20 ativos × 3 endpoints = 60 requisições por dia, dentro do limite de 200. Cache e o snapshot diário evitam chamadas repetidas.
- Obrigatório: testes do adaptador com respostas gravadas (sem chamar a API no CI); unidades e datas descritas nos schemas dos tools.

## Alternativas consideradas

- brapi, plano gratuito: cotações durante o pregão e mais tipos de ativo, mas 1 ativo por requisição, 3 meses de histórico, cerca de 30 minutos de atraso e sem fundamentos nem dividendos no gratuito. Fica como candidata a segundo adaptador.
- HG Brasil: barata, porém fundamentos só nos planos pagos.
- bolsai Pro (R$ 49/mês): libera histórico desde 1986, dividendos e macro. Adiado até o Radar provar valor; a troca é só de plano, sem mudança de código.

## Revisão

Reavaliar ao entrar na F2/F3: se o agente precisar de histórico longo, dividendos ou macro, decidir entre o Pro da bolsai e fontes oficiais gratuitas (ex.: séries do Banco Central) em um novo ADR.

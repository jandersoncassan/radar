# Radar Agent — Plano de Desenvolvimento

Plano vivo do projeto. Toda mudança entra por PR; o histórico de versões é o próprio Git. A v1 em HTML (2026-11-30) fica como registro inicial em [plano-desenvolvimento-v1-2026-11-30.html](plano-desenvolvimento-v1-2026-11-30.html).

## Status das fases

| Fase | Tema | Status | Documento | Tag |
| --- | --- | --- | --- | --- |
| F0 | Fundação | Concluída em 2026-11-30 | [F0](../fases/F0/README.md) | — |
| F1 | market-data-service + MCP server | Em andamento | [F1](../fases/F1/README.md) | `v0.1.0` |
| F2 | Agente mínimo | Planejada | — | `v0.2.0` |
| F3 | RAG | Planejada | — | `v0.3.0` |
| F4 | Relatórios, portal e newsletter | Planejada | — | `v0.4.0` |
| F5 | CI/CD, deploy e operação | Planejada | — | `v0.5.0` |
| F6 | Evals, guardrails e observabilidade | Planejada | — | `v1.0.0` |
| F7 | Ponte para o corporativo | Planejada | — | — |

Cada fase ganha o seu `docs/fases/FX/README.md` no primeiro PR da fase, seguindo o [template](#template-de-documentação-por-fase).

## Visão e objetivos

O Radar Agent é um agente de inteligência de mercado que pesquisa notícias, cruza o que encontra com dados de um backend próprio via MCP e com o próprio histórico via RAG, e publica relatórios e uma newsletter em `radar.jandetech.com`. Ele é, ao mesmo tempo, um produto pessoal e o laboratório onde cada padrão é treinado antes de ir para o corporativo.

### Objetivos de produto

- Relatório semanal automático da watchlist, com fontes citadas
- Análise sob demanda de um ativo ou tema, disparada pelo portal
- Histórico consultável: o agente compara o que vê hoje com o que já analisou
- Newsletter por e-mail com o resumo da semana

### Objetivos de aprendizado

- MCP dos dois lados: construir servidores (Java e Python) e consumi-los a partir do agente
- Agente com tool use, limites de custo e saída estruturada
- RAG de ponta a ponta: ingestão, embeddings, busca híbrida e avaliação de retrieval
- Evals e guardrails como parte do pipeline, não como etapa final
- Fluxo profissional: PRs revisados, CI/CD, deploy, observabilidade e operação

### Princípios

- Caráter informativo: o Radar analisa e cita fontes; não recomenda compra ou venda
- Toda fase termina em produção, com critério de pronto verificável
- Tudo como código e documentado no repositório: infra, prompts, evals e decisões
- Segredos fora do Git, sempre

**Fora de escopo**: execução de ordens, dados em tempo real (tick a tick), multiusuário com cadastro público e app mobile.

## Arquitetura alvo

Um único agente orquestra tudo e só acessa dados por MCP. Todos os serviços rodam num VPS, numa rede interna do Docker, e só o Caddy fica exposto à internet.

```mermaid
flowchart LR
    user([Você no navegador]) -- HTTPS --> caddy
    subgraph vps [VPS Hostinger · Docker Compose · rede interna]
        caddy[Caddy<br/>TLS + auth] --> portal[portal<br/>Next.js]
        portal -- job --> agent[agent<br/>Python + Claude Agent SDK]
        agent -- MCP --> market[market-data-mcp<br/>Java + Spring AI]
        agent -- MCP --> knowledge[knowledge-mcp<br/>Python · RAG]
        portal --> pg[(Postgres + pgvector<br/>market · knowledge · reports · jobs)]
        agent --> pg
        market --> pg
        knowledge --> pg
    end
    agent --> anthropic[API Anthropic<br/>Claude + web search]
    market --> cotacoes[API de cotações B3]
```

| Componente | Papel | Tecnologia |
| --- | --- | --- |
| Caddy | Borda: TLS, roteamento e autenticação do portal | Caddy 2 |
| portal | Lista, filtra e baixa relatórios; dispara análises sob demanda | Next.js (TypeScript) |
| agent | Orquestra a análise, agenda execuções e gera os relatórios | Python + Claude Agent SDK |
| market-data-mcp | Watchlist, cotações e indicadores expostos como tools MCP | Java + Spring Boot + Spring AI |
| knowledge-mcp | Busca no histórico e nos documentos (RAG) exposta como tool MCP | Python + MCP SDK |
| postgres | Banco único, um schema por contexto: `market`, `knowledge`, `reports`, `jobs` | Postgres + pgvector |

Serviços externos: API da Anthropic (modelo e web search), uma API de cotações da B3 e um provedor de e-mail.

**Fluxo agendado**: toda segunda de manhã, o scheduler aciona o agente, que lê a watchlist e as cotações no market-data-mcp, pesquisa notícias na web, consulta o histórico no knowledge-mcp, escreve o relatório, salva em `reports`, indexa o próprio relatório no RAG e envia a newsletter.

**Fluxo sob demanda**: o portal grava um job em `jobs`; o worker do agente pega o job, roda o mesmo fluxo para o ativo ou tema pedido e o relatório aparece no portal.

## Stack e decisões

A stack mistura Java e Python de propósito: é o mesmo cenário do corporativo, em que o agente fala com sistemas Java por MCP. As escolhas "em aberto" se decidem na fase indicada e viram ADR.

| Camada | Escolha | Fase | Por quê |
| --- | --- | --- | --- |
| Agente | Python 3.13 + Claude Agent SDK | F2 | Mesmo motor do Claude Code; tool use, MCP e subagentes prontos |
| Modelo | Claude Sonnet como padrão; Haiku para tarefas simples | F2 | Equilíbrio custo e qualidade; o modelo fica em configuração |
| Busca web | Web search da API da Anthropic | F2 | Sem outro fornecedor; fontes já vêm citadas |
| MCP de dados | Java 25 + Spring Boot + Spring AI MCP Server (Streamable HTTP) | F1 | Padrão do corporativo: expor sistemas Java como tools |
| Cotações | bolsai, plano gratuito, atrás da porta `MarketDataProvider` ([ADR-007](../adr/ADR-007-provedor-cotacoes-bolsai.md)) | F1 | Cotação, estatísticas e fundamentos grátis; histórico próprio via snapshot diário |
| RAG | Postgres + pgvector, busca híbrida (vetor + texto) | F3 | Um banco só, sem infra extra no VPS de 8 GB |
| Embeddings | Provedor em aberto (API ou modelo local) | F3 | Qualidade em português e custo |
| Portal | Next.js (TypeScript) | F4 | Lista, download e disparo de jobs |
| Relatórios | Markdown → HTML e PDF | F4 | Um formato fonte, várias saídas |
| E-mail | Provedor transacional (em aberto) | F4 | Plano gratuito basta para uso pessoal |
| Observabilidade | OpenTelemetry + Langfuse (Cloud ou self-host, em aberto) | F6 | Trace por execução, custo e latência |
| Infra | Hostinger KVM 2, Docker Compose, Caddy, GHCR, GitHub Actions | F0 | Provisionado e endurecido |

Decisões registradas: [docs/adr](../adr/README.md) (ADR-001 a ADR-007).

## Forma de trabalho

- Monorepo `radar` ([ADR-001](../adr/ADR-001-monorepo.md)); IntelliJ para o `market-data-mcp`, VS Code para `agent`, `knowledge-mcp`, `portal` e infra; Claude Code guiado pelo `CLAUDE.md`
- `main` protegida por ruleset: PR obrigatório, check de CI obrigatório, sem force push, squash merge com o título do PR
- Branches curtas (`feat/f1-...`, `fix/...`, `docs/...`) e Conventional Commits
- Tag ao fechar cada fase
- Documentação junto com o código: README da fase, ADR para decisões, runbook para operação

## F0 Fundação

**Status**: concluída em 2026-11-30. Detalhes e lições aprendidas em [docs/fases/F0](../fases/F0/README.md).

Entregue: VPS endurecido ([runbook](../runbooks/vps-hostinger.md)), domínio e HTTPS, repositório público com rulesets, secret scanning e push protection, monorepo, ADR-001 a 006, CI de docs e infra, Caddy servindo `radar.jandetech.com` a partir do Compose do repositório.

## F1 market-data-service + MCP server

**Objetivo**: um backend Spring Boot que guarda a watchlist, busca cotações e calcula indicadores, exposto como MCP server. É o mesmo padrão para expor sistemas internos ao agente no corporativo.

### Escopo

- Domínio: watchlist e carteira fictícia, schema `market` versionado com Flyway
- Porta `MarketDataProvider` com o adaptador da bolsai: normalização de unidades e datas, cache, timeout e retry
- Snapshot diário (cotação e estatísticas) gravado no Postgres, formando o histórico próprio
- Tools MCP somente leitura: `list_watchlist`, `get_quote`, `get_risk_stats`, `get_fundamentals`, `get_history`
- Alteração da watchlist fora do agente, por endpoint REST administrativo
- Testes unitários e de integração com Testcontainers
- Container na rede interna, sem porta publicada
- CI do app: build, testes e análise estática no PR

### Critério de pronto

- [ ] Tools listados e chamados pelo MCP Inspector
- [ ] Claude Code conectado ao servidor, respondendo "como está minha watchlist?" só com os tools
- [ ] Rodando no VPS, acessível apenas pela rede interna do Docker
- [ ] CI verde e tag `v0.1.0`

**Aprendizado-chave**: desenhar tools MCP (nomes, descrições e schemas) que um modelo usa bem, e manter escrita fora do alcance do agente.

## F2 Agente mínimo

**Objetivo**: o primeiro relatório real, de ponta a ponta. O agente lê a watchlist pelo MCP, pesquisa notícias na web e escreve uma análise com fontes citadas.

### Escopo

- App `agent` em Python com o Claude Agent SDK, conectado ao `market-data-mcp`
- Web search habilitado, com as fontes guardadas junto do relatório
- Contrato do relatório em `contracts/`: JSON estruturado (ativos, fatos, fontes, alertas) e Markdown gerado a partir dele
- Prompts versionados em arquivo, separados do código
- Limites por execução: número máximo de turnos, timeout e teto de custo
- CLI: `radar run --watchlist` e `radar run --ticker PETR4`
- Registro de cada execução: duração, tokens, custo e tools chamados
- Primeiros 10 casos do golden set salvos em `evals/` a partir de execuções reais

### Critério de pronto

- [ ] Relatório da watchlist gerado no VPS por um comando, com fontes verificáveis
- [ ] Execução respeita o teto de custo e para com erro claro quando estoura
- [ ] Custo médio por relatório medido e registrado na doc da fase
- [ ] Tag `v0.2.0`

**Aprendizado-chave**: o loop do agente na prática, quando usar tool ou deixar o modelo raciocinar, e como controlar custo e saída estruturada.

## F3 RAG

**Objetivo**: dar memória ao agente. Ele passa a comparar o presente com relatórios anteriores e com documentos de RI, por meio de um segundo MCP server, agora em Python.

### Escopo

- Schema `knowledge` com pgvector e índice HNSW
- Ingestão: relatórios do próprio Radar, notícias já coletadas e PDFs de RI
- Chunking por seção, com metadados (ativo, data, fonte, tipo)
- Busca híbrida: similaridade vetorial combinada com busca textual do Postgres, filtrada por ativo e período
- App `knowledge-mcp` com os tools `search_knowledge` e `get_document`
- Indexação automática de cada relatório novo
- Conjunto de 20 perguntas com o trecho esperado, para medir o retrieval

### Critério de pronto

- [ ] Relatório novo cita explicitamente uma análise anterior quando ela existe
- [ ] recall@5 medido no conjunto de perguntas e registrado na doc da fase
- [ ] Escolha de embeddings registrada em ADR, com o resultado da comparação
- [ ] Tag `v0.3.0`

**Aprendizado-chave**: RAG que se mede. Chunking, metadados e busca híbrida decididos por número, não por intuição.

## F4 Relatórios, portal e newsletter

**Objetivo**: transformar o núcleo em produto. O relatório sai sozinho toda semana, fica no portal para download e chega por e-mail.

### Escopo

- Render do relatório em HTML e PDF a partir do Markdown, com layout próprio
- Schema `reports` com metadados e arquivos em volume persistente
- Fila simples em `jobs` (Postgres), com status: pendente, rodando, concluído, falhou
- Scheduler semanal no `agent` e worker que consome a fila
- Portal Next.js: lista com filtros por ativo e data, visualização, download em PDF e botão "analisar agora"
- Acesso ao portal protegido (autenticação no Caddy ou login único)
- Newsletter: resumo da semana com link para o relatório completo

### Critério de pronto

- [ ] Relatório semanal gerado sem intervenção, visível no portal e recebido por e-mail
- [ ] Análise sob demanda disparada pelo portal aparece pronta na lista
- [ ] Portal inacessível sem autenticação
- [ ] Tag `v0.4.0`

**Aprendizado-chave**: agente assíncrono de verdade, com fila, estados de execução e falhas que não se perdem.

## F5 CI/CD, deploy e operação

**Objetivo**: merge na `main` vira deploy em produção sem ninguém entrar no servidor, com rollback simples e alerta quando algo cair.

### Escopo

- Workflows por app com filtro de caminho: lint, testes, build da imagem, scan com Trivy e push no GHCR com a tag do commit
- Job de deploy via SSH com um usuário `deploy` dedicado, chave própria e permissão só para o Compose
- Ambiente `production` no GitHub com aprovação manual antes do deploy
- Healthchecks em todos os containers e limites de memória para caber nos 8 GB
- Rollback para a tag anterior com um comando documentado
- Backup diário do Postgres com cópia fora do VPS e teste de restore
- Monitoramento de disponibilidade (Uptime Kuma) com alerta no e-mail ou celular
- Renovação de dependências com Dependabot (já ativo desde a F0)

### Critério de pronto

- [ ] Um PR mergeado chega a produção sem acesso manual ao VPS
- [ ] Rollback executado de verdade uma vez e cronometrado
- [ ] Restore do backup testado num banco limpo
- [ ] Alerta recebido ao derrubar um container de propósito
- [ ] Tag `v0.5.0`

**Aprendizado-chave**: entrega contínua com segurança (menor privilégio, imagens escaneadas) e operação que se prova com testes de falha.

## F6 Evals, guardrails e observabilidade

**Objetivo**: provar com números que o agente é bom e continua bom. Uma mudança de prompt, modelo ou tool que piora a qualidade é barrada no PR.

### Escopo

- Golden set com 30 a 50 casos, crescendo desde a F2
- Rubrica avaliada por LLM-as-judge: fidelidade às fontes, cobertura da watchlist, uso correto dos números do MCP, ausência de recomendação de investimento
- Checagens determinísticas: schema do JSON, toda afirmação com fonte, números conferidos contra o MCP
- Evals no CI como check obrigatório, com um limite mínimo de score
- Guardrails contra prompt injection: conteúdo da web e dos documentos tratado como dado não confiável, agente sem tools de escrita, saída validada antes de publicar
- Tracing por execução com OpenTelemetry e Langfuse: cada passo, tool, latência e custo
- Painel de custo por relatório e alerta quando o gasto mensal passar do teto

### Critério de pronto

- [ ] Um PR que piora o score de propósito é bloqueado pelo CI
- [ ] Uma página com instrução maliciosa é ignorada pelo agente, com caso no golden set
- [ ] Trace completo de uma execução visível no painel
- [ ] Tag `v1.0.0`: o Radar está completo

**Aprendizado-chave**: qualidade de agente como engenharia, com evals versionados, guardrails testados e observabilidade que explica cada resposta.

## F7 Ponte para o corporativo

**Objetivo**: transformar o que o Radar provou numa proposta de piloto no trabalho. O candidato natural é um agente de triagem de incidentes PIX, somente leitura.

| Padrão provado no Radar | Equivalente no piloto PIX |
| --- | --- |
| `market-data-mcp` em Spring AI | MCP sobre logs, estado do ledger e status de transações, só leitura |
| `knowledge-mcp` com RAG | RAG sobre runbooks, postmortems e documentação dos serviços |
| Web search com fontes citadas | Diagnóstico com evidências citadas (linhas de log, IDs de transação) |
| Relatório no portal e e-mail | Diagnóstico postado no canal do incidente ou no ticket |
| Golden set de relatórios | Golden set de incidentes já resolvidos |
| Guardrails e tracing | Trilha de auditoria completa e mascaramento de dados pessoais |

### Escopo

- Arquitetura de referência do agente corporativo, derivada da do Radar
- Checklist de conformidade: LGPD, dados de clientes, onde os dados podem ser processados, trilha de auditoria
- Plano de rollout: shadow mode, depois assistido, depois autônomo só nas faixas de confiança
- Métricas de sucesso do piloto: tempo de triagem, acerto do diagnóstico e horas de N2 economizadas

### Critério de pronto

- [ ] Documento de arquitetura de referência revisado
- [ ] Proposta de piloto apresentada, com escopo, riscos e métricas

**Aprendizado-chave**: levar um padrão de agente de um projeto pessoal para um ambiente regulado, sabendo exatamente o que muda e o que não muda.

## Riscos, custos e decisões em aberto

| Risco | Mitigação | Fase |
| --- | --- | --- |
| Gasto com a API da Anthropic foge do controle | Teto por execução, limite mensal no console da Anthropic, alerta de custo | F2, F6 |
| Escopo cresce e nenhuma fase fecha | Fase só fecha pelo critério de pronto; ideia nova vai para o backlog | Todas |
| API de cotações gratuita muda limites ou termos | Cliente isolado atrás de uma interface; cache local | F1 |
| Prompt injection vindo de páginas e PDFs | Conteúdo externo como dado não confiável, agente sem tools de escrita, casos no golden set | F2, F6 |
| 8 GB de RAM ficam curtos (JVM, Postgres, Next.js) | Limites de memória por container, JVM ajustada, medir antes de crescer o plano | F5 |
| Conteúdo lido como recomendação de investimento | ADR-006, aviso em todo relatório, critério na rubrica de evals | F2, F6 |
| Perda de dados no VPS | Backup diário fora do VPS e restore testado | F5 |

### Custos recorrentes

| Item | Custo |
| --- | --- |
| VPS Hostinger KVM 2 | Já contratado |
| Domínio `jandetech.com` | Grátis no 1º ano; conferir a renovação |
| API da Anthropic | Variável; teto mensal a definir antes da F2 |
| Embeddings, cotações, e-mail, Langfuse | Planos gratuitos devem bastar; confirmar em cada fase |
| GitHub | Gratuito (repositório público) |

### Decisões

- [x] Repositório público (F0, 2026-11-30)
- [x] Provedor de cotações da B3: bolsai gratuito (F1, 2026-12-08, ADR-007)
- [ ] Teto mensal de gasto com a API da Anthropic (F2)
- [ ] Provedor de embeddings (F3)
- [ ] Provedor de e-mail (F4)
- [ ] Langfuse Cloud ou self-host (F6)

## Template de documentação por fase

Cada fase tem um `docs/fases/FX/README.md` com esta estrutura. Ele nasce no primeiro PR da fase e fecha no último.

```markdown
# FX — <nome da fase>

Status: em andamento | concluída em <data> · Tag: vX.Y.Z

## Objetivo
Uma frase: o que existe em produção ao final da fase.

## Escopo
- Dentro:
- Fora:

## Decisões
- ADR-00X: <título> (link)

## Arquitetura da fase
Diagrama ou descrição do que mudou em relação à fase anterior.

## Como rodar localmente
Comandos, variáveis de ambiente (.env.example) e dependências.

## Como testar
Testes automatizados, testes manuais e o que observar.

## Deploy
O que muda no Compose, no CI/CD e no VPS.

## Critério de pronto
- [ ] ...

## Métricas
Custo por execução, latência, recall@k, score de evals (o que se aplicar).

## Lições aprendidas
O que funcionou, o que não funcionou, o que levar para o corporativo.

## Próximos passos
O que fica para a próxima fase ou para o backlog.
```

## Registro de mudanças do plano

| Data | Mudança |
| --- | --- |
| 2026-12-08 | Plano migrado para o repositório em Markdown; F0 concluída; repositório público decidido |
| 2026-11-30 | v1 do plano (HTML) |

# ADR-004: Docker Compose num único VPS; só o Caddy é exposto

- **Status**: Aceito
- **Data**: 2026-11-30
- **Fase**: F0

## Contexto

O VPS Hostinger KVM 2 (Ubuntu 24.04 com Docker) já está provisionado e endurecido: SSH só por chave, firewall do painel liberando 22, 80 e 443, atualizações automáticas. O projeto é pessoal, com custo fixo baixo.

## Decisão

Todos os serviços rodam com Docker Compose no VPS. Só o Caddy publica portas (80 e 443) e faz TLS automático; os demais serviços ficam numa rede interna do Docker, sem `ports:`.

## Consequências

- Positivas: ambiente local e produção com o mesmo Compose; deploy simples; superfície de ataque mínima.
- Negativas e riscos: sem alta disponibilidade; recursos limitados a 8 GB de RAM; o firewall do Docker contorna o `ufw`, por isso o filtro fica no firewall do painel da Hostinger.
- Obrigatório: nenhum serviço interno com `ports:`; limites de memória por container; healthchecks.

## Alternativas consideradas

- Kubernetes (k3s): bom aprendizado, mas excesso de complexidade para um VPS e uma pessoa nesta etapa.
- PaaS gerenciado: menos operação, porém tira do escopo o aprendizado de deploy e operação.

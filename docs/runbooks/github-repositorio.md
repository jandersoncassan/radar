# Runbook: configuração do repositório no GitHub

Como o repositório `jandersoncassan/radar` foi configurado na F0 (2026-11-30), na ordem. Serve para recriar a configuração ou aplicar o mesmo padrão em outro repositório.

Resultado: a `main` só recebe código por PR com o CI verde, em squash merge, e um segredo real é barrado antes de chegar ao GitHub.

## 1. Criar o repositório

Em `github.com/new`:

| Campo | Valor |
| --- | --- |
| Nome | `radar` |
| Visibilidade | Public (Actions sem limite de minutos, regras completas, portfólio) |
| Add a README | Sim |
| .gitignore | Nenhum (o do monorepo é versionado no próprio repositório) |
| Licença | MIT |

## 2. Segurança

**Settings → Advanced Security** (ou Code security):

- **Secret scanning**: Enabled
- **Push protection**: Enabled. Bloqueia o push quando o commit contém um token reconhecido.
- **Dependabot alerts** e **Dependabot security updates**: Enabled

As atualizações de versão ficam em `.github/dependabot.yml` (GitHub Actions e imagens do Compose, semanais). Os PRs do Dependabot passam pelo mesmo CI e pelas mesmas regras.

## 3. Merge de pull requests

**Settings → General → Pull Requests**:

| Opção | Valor | Motivo |
| --- | --- | --- |
| Allow merge commits | Desmarcado | Evita commits de merge na `main` |
| Allow squash merging | Marcado, mensagem padrão **Pull request title** | Um commit por entrega, com o título em Conventional Commits |
| Allow rebase merging | Desmarcado | Um único caminho de merge |
| Automatically delete head branches | Marcado | Branch remoto apagado após o merge |

## 4. Ruleset da `main`

**Settings → Rules → Rulesets → New ruleset → New branch ruleset**:

| Campo | Valor |
| --- | --- |
| Ruleset name | `main-protegida` |
| Enforcement status | Active |
| Bypass list | Vazia (nem o dono passa por cima) |
| Target branches | **Add target → Include default branch** |

Regras marcadas:

- **Restrict deletions**: a `main` não pode ser apagada
- **Require linear history**: impede merge commits
- **Require a pull request before merging**: 0 aprovações enquanto o projeto tem uma pessoa só
- **Require status checks to pass**: check `docs e infra`
- **Block force pushes**

### Armadilhas

- Sem **Target branches** o ruleset não se aplica a nada e o GitHub avisa: "This ruleset does not target any resources and will not be applied".
- O check só aparece para seleção depois que o CI roda pela primeira vez. Na F0 ele foi adicionado depois do primeiro PR.
- O nome do check é o `name` do job no workflow. Se o job for renomeado, o ruleset passa a esperar um check que não existe mais e todo PR fica bloqueado: atualize o ruleset no mesmo PR.

## 5. Como o CI é acionado

Workflow: `.github/workflows/ci.yml`.

| Evento | Quando | Para quê |
| --- | --- | --- |
| `pull_request` | Todo PR aberto ou atualizado, de qualquer branch | Gera o check `docs e infra`, exigido pelo ruleset |
| `push` em `main` | Depois de cada merge | Confirma que a `main` continua verde |

Detalhes:

- `permissions: contents: read`: o workflow só lê o repositório
- `concurrency`: um push novo no mesmo PR cancela a execução anterior
- Etapas: lint de Markdown, lint de YAML, validação do `docker-compose.yml` e do `Caddyfile`
- Novas fases acrescentam jobs (ou workflows por app com `paths:`) e os novos checks entram no ruleset

## 6. Fluxo do dia a dia

```bash
git checkout main && git pull
git checkout -b feat/f1-descricao
# ... trabalho ...
git add . && git commit -m "feat(market-data-mcp): descrição"
git push -u origin feat/f1-descricao
```

No GitHub: abrir o PR (o template já traz o checklist), esperar o check verde, **Squash and merge**. Depois, no computador:

```bash
git checkout main && git pull
git branch -d feat/f1-descricao
```

Arquivo executável criado no Windows: `git update-index --chmod=+x caminho/arquivo.sh` antes do commit.

## 7. Testes de verificação

Rode ao configurar e sempre que mexer nas regras.

| Teste | Como | Esperado |
| --- | --- | --- |
| Push direto na `main` | `git commit --allow-empty -m "teste" && git push` na `main` | `push declined due to repository rule violations`; depois `git reset --hard HEAD~1` |
| PR com CI vermelho | Abrir um PR que quebra o lint | Botão de merge bloqueado |
| Push protection | Gerar um fine-grained token sem permissões e expiração de 1 dia, commitar num branch de teste e dar push | `GH013: Secret detected`; depois **revogar o token** e apagar o branch local |

Chaves inventadas não disparam o push protection: ele só reconhece formatos de token reais.

## 8. Próximas fases

- F2: secret `ANTHROPIC_API_KEY` em **Settings → Secrets and variables → Actions**, usado só pelos evals no CI
- F5: environment `production` com aprovação manual, secrets de deploy (chave SSH do usuário `deploy`) e novos checks obrigatórios por app
- F6: check de evals obrigatório no ruleset

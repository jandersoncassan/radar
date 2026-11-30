# Runbook: VPS Hostinger do Radar

Como o VPS foi provisionado e endurecido em 2026-11-28, na ordem. Serve para recriar o servidor do zero e para consulta em emergências.

## 0. Contratação

| Item | Escolha | Motivo |
| --- | --- | --- |
| Plano | KVM 2 (2 vCPU, 8 GB, 100 GB NVMe) | A stack completa usa 3 a 5 GB de RAM |
| Sistema | Ubuntu 24.04 with Docker | Docker e Compose pré-instalados; habilita o Docker Manager |
| Docker Manager | Sim | Visualizar containers e logs no hPanel |
| Monarx | Não | Focado em sites PHP/WordPress; não protege esta stack |
| Painel de controle | Nenhum | O deploy é via Git e Compose |
| Senha root | 20+ caracteres, no gerenciador de senhas | Só para emergência |
| Chave SSH | `id_ed25519.pub` adicionada no setup | Primeiro acesso já seguro |

## 1. Chave SSH e atalho (no seu computador)

```bash
ssh-keygen -t ed25519 -C "jande@radar"   # Enter no caminho, defina passphrase
cat ~/.ssh/id_ed25519.pub                 # cole no hPanel
```

`~/.ssh/config`:

```text
Host radar
    HostName <IP do VPS>
    User jande
    IdentityFile ~/.ssh/id_ed25519
```

O IP é o do VPS (hPanel → VPS → Gerenciar), não o do `ipconfig`.

## 2. Primeiro acesso

```bash
ssh root@<IP do VPS>    # responda "yes" ao fingerprint na primeira vez
```

Conferir o fingerprint pelo terminal do navegador do hPanel: `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`.

## 3. Atualizar e conferir o Docker

```bash
apt update && apt upgrade -y          # mantenha a versão local de arquivos de config
ls /var/run/reboot-required           # se existir: reboot
docker --version && docker compose version
```

Versões em 2026-11-28: Docker 29.10.1, Compose v5.8.1.

## 4. Usuário não-root

```bash
adduser jande
usermod -aG sudo,docker jande
rsync --archive --chown=jande:jande ~/.ssh /home/jande
```

Teste num terminal novo antes de fechar o root: `ssh jande@<IP>`, `sudo whoami` (root) e `docker ps`.

Estar no grupo `docker` equivale a acesso root; aceitável para VPS pessoal.

## 5. Hardening do SSH

`/etc/ssh/sshd_config.d/00-hardening.conf` (o prefixo `00-` vence o `50-cloud-init.conf`):

```text
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
AllowUsers jande
MaxAuthTries 3
```

```bash
sudo sshd -t && sudo systemctl restart ssh
sudo sshd -T | grep -Ei 'permitrootlogin|passwordauthentication|allowusers'
```

Testes: `ssh radar` entra; `ssh root@<IP>` retorna `Permission denied (publickey)`.

## 6. Firewall (hPanel, não ufw)

O Docker escreve direto no iptables e contorna o `ufw`. O filtro fica no firewall do hPanel (VPS → Segurança → Firewall), configuração `radar-fw`:

| Ação | Protocolo | Porta | Origem |
| --- | --- | --- | --- |
| Accept | TCP | 22 | Any |
| Accept | TCP | 80 | Any |
| Accept | TCP | 443 | Any |
| Drop | Any | Any | Any |

Apague qualquer regra padrão `Accept · TCP · Any · Any`: ela abre todas as portas e anula o Drop.

## 7. Atualizações automáticas

```bash
sudo timedatectl set-timezone America/Sao_Paulo
sudo apt install -y unattended-upgrades
printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\n' | sudo tee /etc/apt/apt.conf.d/20auto-upgrades
```

`/etc/apt/apt.conf.d/52unattended-upgrades-local`:

```text
Unattended-Upgrade::Automatic-Reboot "true";
Unattended-Upgrade::Automatic-Reboot-Time "04:00";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
```

Simulação: `sudo unattended-upgrade --dry-run --debug 2>&1 | tail -n 20`.

## 8. Domínio e DNS

Domínio `jandetech.com` (Hostinger, grátis no 1º ano). Registros A apontando para o IP do VPS:

| Tipo | Nome | Conteúdo |
| --- | --- | --- |
| A | `@` | IP do VPS (atualize o registro existente) |
| A | `radar` | IP do VPS |

Nunca dois registros A com o mesmo nome. Teste: `nslookup radar.jandetech.com`.

## Deploy do Radar

Primeira vez (F0):

```bash
git clone https://github.com/jandersoncassan/radar.git ~/radar
cd ~/radar/infra/compose && cp .env.example .env && nano .env
docker compose up -d
```

Depois: `~/radar/infra/scripts/deploy.sh`.

## Acesso de emergência

| Situação | Como entrar | Credencial |
| --- | --- | --- |
| Dia a dia | `ssh radar`, depois `sudo` ou `sudo -i` | Passphrase da chave + senha do jande |
| Trancado fora do SSH | hPanel → Terminal do navegador, usuário root | Senha root |

Desfazer o hardening pelo terminal do navegador:

```bash
rm /etc/ssh/sshd_config.d/00-hardening.conf && systemctl restart ssh
```

## Problemas conhecidos

- `client_loop: send disconnect: Connection reset`: a conexão caiu; abra outro terminal e tente `ssh radar`.
- `Enter passphrase for key` é a passphrase da chave (correto). `usuario@host's password:` indica que o servidor ainda aceita senha (não deveria).
- `20auto-upgrades` sem a linha `Unattended-Upgrade "1"`: escreva o arquivo direto (passo 7).

<p align="center">
  <img src="docs/code-banner.png" alt="CODE v0.1.2" width="900">
</p>

# CODE para MacBook (coded-V1)

[![CODE](https://img.shields.io/badge/CODE-v0.1.2-7C3AED?style=for-the-badge)](https://github.com/gabriel04112013gg-tech/coded-V1-mac)
[![macOS](https://img.shields.io/badge/macOS-Apple%20Silicon%20%7C%20Intel-111111?style=for-the-badge&logo=apple)](https://github.com/gabriel04112013gg-tech/coded-V1-mac)
[![Homebrew](https://img.shields.io/badge/Homebrew-anomalyco%2Fopencode--v2-FBB040?style=for-the-badge)](https://github.com/gabriel04112013gg-tech/coded-V1-mac)
[![Licença](https://img.shields.io/badge/licen%C3%A7a-MIT-blue?style=for-the-badge)](https://github.com/gabriel04112013gg-tech/coded-V1-mac/blob/main/LICENSE)

**CODE** é um MOD do [OpenCode](https://opencode.ai) com identidade própria, agentes, comandos, plugins, tema, sala multiplayer e trava de propriedade por token. Esta é a **versão macOS (MacBook)**: mesma ideia do CODE, sem systemd, GNOME, X11 ou xdotool.

- **Desenvolvedor:** Gabriel
- **Template/base:** OpenCode — todos os créditos ao projeto original
- **Versão:** `0.1.2` (ver `VERSION`)

## Modos e arquitetura

Veja [MODOS.md](MODOS.md) — o que é nativo do OpenCode, o que adicionamos, a lista de agents/commands desta edição e como funciona o `coded-unlock`.

## Instalação (Homebrew)

Pré-requisitos: [Homebrew](https://brew.sh) e Python 3. O instalador cuida do resto e pede confirmação antes de cada mudança.

```bash
# Instale o Homebrew (se ainda não tiver):
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Clone este repo e rode o instalador:
git clone https://github.com/gabriel04112013gg-tech/coded-V1-mac.git
cd coded-V1-mac
chmod +x install-mac.sh
./install-mac.sh
```

O instalador:

1. roda `brew install anomalyco/tap/opencode-v2` se o OpenCode v2 não estiver instalado;
2. aplica o rebrand via `share/coded/rebrand.py` no binário real do Homebrew;
3. cria `~/.opencode/bin/opencode` como link para esse binário;
4. instala `coded`, `coded-preserve`, `coded-update`, `coded-unlock`, `coded-id` e `coded-data` em `~/.local/bin`;
5. copia `config/opencode/` para `~/.config/opencode/` e os docs para `~/.local/share/doc/coded-v1/`;
6. guarda uma cópia do pacote em `~/.local/share/coded/release/` e registra a versão em `~/.local/share/coded/.opencode-version`;
7. gera o token de alteração em `~/.config/opencode/.coded-token` (`600`) e oferece colocar `~/.local/bin` no `~/.zshrc`.

Para não responder perguntas (ex.: chamado pelo `coded-preserve`): `./install-mac.sh --yes`.

## Atualização automática

Você atualiza o OpenCode com Homebrew; o CODE se reaplica sozinho.

```bash
brew upgrade anomalyco/tap/opencode-v2   # você atualiza o binário
coded                                   # o CODE detecta a troca e se reaplica
```

A cada execução, `coded` chama `coded-preserve`, que compara a versão registrada com a atual e verifica o rebrand. Se algo mudou, ele faz backup do binário novo, reaplica o rebrand e restaura os arquivos a partir de `~/.local/share/coded/release/`.

```bash
coded-preserve --check     # 0 = OK; 10 = atualização pendente; 11 = rebrand ausente
coded-preserve --force     # reaplica mesmo sem mudança de versão
tail -f ~/.local/share/coded/preserve.log
```

O comando `/update` permite ajustar a versão do CODE e reaplicar o rebrand com confirmação explícita. O `coded-update` **nunca** baixa binários nem roda `upgrade` por conta própria.

## O que inclui / não inclui

| Incluído | Conteúdo |
|---|---|
| `bin/` | `coded`, `coded-preserve`, `coded-update`, `coded-unlock`, `coded-id`, `coded-data` |
| `share/coded/` | `rebrand.py` |
| `config/opencode/` | agents, commands, plugins (`coded-guard`, `settings-hub`, `title-brand`, `shared-memory`, `pet-lifecycle`), skills, tema e `opencode.jsonc` |
| `docs/` | documentação de referência |
| `scripts/` | `package.sh` (reempacotagem) |
| `install-mac.sh`, `VERSION`, `.gitignore`, `README.md`, `ABOUT.md`, `LICENSE` | instalador macOS e metadados |

| Não incluído | Motivo |
|---|---|
| `share/systemd/`, `share/applications/`, `share/icons/` | unit files e atalhos GNOME/Linux |
| `bin/coded-discreet`, `bin/coded-appearance` | dependem de X11 / GNOME Terminal (`xdotool`, `gsettings`) |
| `bin/coded-antihack`, `bin/coded-alert.py`, `bin/coded-alarm.py`, `bin/coded-boot-ritual`, `bin/coded-app` | anti-hack com `systemctl`/PyQt6 e launcher de `.desktop` |
| `bin/coded-pensativo-shot`, `pet/` | captura com Chromium headless e mascote de desktop Linux |
| `install.sh` (Linux) | substituído por `install-mac.sh` |
| Binário do OpenCode (~263 MB) | instalado pelo Homebrew |
| `.env`, `*.db`, `.coded-token`, `.coded-auth`, `.coded-dev-license.json`, `CODE-TOKEN.txt`, `service.json`, `memory/`, `pentest/`, `hydra.restore` | segredos, estado pessoal e dados de sessão — nunca versionados |

Nesta edição não há cobranças, servidor de pagamentos nem webhook. O apoio é apenas por PIX.

## Segurança

- `coded-guard` exige `coded-unlock <token>` para alterar arquivos do CODE fora do `/update`; o plugin `settings-hub` também pede o token para o modo de desenvolvedor.
- Permissões padrão do OpenCode mantidas em `ask` para `shell` e `edit`.
- O token é gerado localmente com `secrets.token_hex(16)`, gravado com modo `600` e nunca entra no repositório.
- Credenciais e dados de sessão são filtrados na cópia de preservação e no `scripts/package.sh`.

```bash
coded-unlock status     # consulta se está desbloqueado
coded-unlock <token>    # autoriza alterações (sem expiração)
coded-unlock lock       # revoga a autorização
```

## Apoio

Se quiser apoiar o projeto, use a chave PIX (Gmail):

```text
gabriel04112013gg@gmail.com
```

Créditos: **Gabriel** (desenvolvedor) · **OpenCode** (template e motor original).

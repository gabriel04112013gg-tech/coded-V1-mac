#!/usr/bin/env bash
# CODE (coded-V1) para macOS — instalador do pacote MacBook.
# Uso: ./install-mac.sh [--yes]
#   --yes / -y   : não perguntar (usado pelo coded-preserve)
#   --no-apps    : aceito por compatibilidade (macOS não usa .desktop)
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_HOME="${HOME}"
YES=0

for arg in "$@"; do
  case "$arg" in
    -y|--yes) YES=1 ;;
    --no-apps|--with-apps) : ;;
    *) echo "Argumento desconhecido: $arg" >&2; exit 2 ;;
  esac
done

STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="${TARGET_HOME}/.config/coded-v1-backups/${STAMP}"
LOCAL_BIN="${TARGET_HOME}/.local/bin"
STATE_DIR="${TARGET_HOME}/.local/share/coded"
LINK_DIR="${TARGET_HOME}/.opencode/bin"

log() { printf '%s\n' "$*"; }

confirm() {
  local msg="$1" ans
  [ "$YES" -eq 1 ] && return 0
  read -r -p "$msg [s/N] " ans || return 1
  case "$ans" in
    s|S|sim|SIM|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

file_mode() {
  if stat -f %Lp "$1" >/dev/null 2>&1; then
    stat -f %Lp "$1"
  else
    stat -c %a "$1"
  fi
}

backup_if_exists() {
  local dest="$1" rel target
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    rel="${dest#${TARGET_HOME}/}"
    target="${BACKUP_DIR}/${rel}"
    mkdir -p "$(dirname "$target")"
    cp -a "$dest" "$target"
  fi
}

install_file() {
  local src="$1" dest="$2" mode
  mkdir -p "$(dirname "$dest")"
  backup_if_exists "$dest"
  mode="$(file_mode "$src")"
  sed -e "s|__HOME__|${TARGET_HOME}|g" -e "s|__ROOM_ID__|${ROOM_ID}|g" "$src" > "$dest"
  chmod "$mode" "$dest"
}

install_exec() {
  install_file "$1" "$2"
  chmod +x "$2"
}

install_tree() {
  local src="$1" dst="$2" item rel dest
  while IFS= read -r -d '' item; do
    rel="${item#${src}/}"
    dest="${dst}/${rel}"
    install_file "$item" "$dest"
  done < <(find "$src" -type f -print0)
}

log "CODE (coded-V1) — instalação macOS em ${TARGET_HOME}"
log "Backup do que for substituído: ${BACKUP_DIR}"
if ! confirm "Instalar/substituir os arquivos do CODE para MacBook?"; then
  log "Cancelado. Nenhum arquivo foi alterado."
  exit 1
fi

# ID da sala de programação multiplayer: preserva o atual ou gera um novo.
ROOM_ID="$(grep -o '"room_id"[[:space:]]*:[[:space:]]*"[^"]*"' \
  "${TARGET_HOME}/.config/opencode/opencode.jsonc" 2>/dev/null \
  | head -1 | sed 's/.*"\([^"]*\)"$/\1/' || true)"
[ -n "$ROOM_ID" ] || ROOM_ID="$(python3 -c 'import uuid; print(uuid.uuid4())')"

# 1. Homebrew e Python 3.
if ! command -v brew >/dev/null 2>&1; then
  log "ERRO: Homebrew não encontrado. Instale em https://brew.sh e rode novamente." >&2
  exit 1
fi
if ! command -v python3 >/dev/null 2>&1; then
  log "python3 não encontrado (necessário para o rebrand)."
  if confirm "Instalar python3 com 'brew install python'?"; then
    brew install python
  else
    log "Instale o Python 3 e rode este instalador novamente." >&2
    exit 1
  fi
fi

# 2. OpenCode v2 via Homebrew. O rebrand é aplicado sobre esse binário.
if command -v opencode >/dev/null 2>&1; then
  BREW_BIN="$(command -v opencode)"
else
  BREW_BIN="$(brew --prefix)/bin/opencode"
fi

if ! brew list --versions opencode-v2 >/dev/null 2>&1 || [ ! -x "$BREW_BIN" ]; then
  log ""
  log "OpenCode v2 não encontrado via Homebrew."
  if confirm "Rodar 'brew install anomalyco/tap/opencode-v2'?"; then
    brew install anomalyco/tap/opencode-v2
    BREW_BIN="$(command -v opencode 2>/dev/null || printf '%s/bin/opencode' "$(brew --prefix)")"
  else
    log "Instale com: brew install anomalyco/tap/opencode-v2" >&2
    exit 1
  fi
fi
[ -x "$BREW_BIN" ] || { log "ERRO: binário do OpenCode não encontrado: $BREW_BIN" >&2; exit 1; }

# Os wrappers do CODE usam ~/.opencode/bin/opencode. No macOS esse caminho
# é um link para o binário do Homebrew (assim brew upgrade é detectado depois).
mkdir -p "$LINK_DIR"
if [ -e "${LINK_DIR}/opencode" ] || [ -L "${LINK_DIR}/opencode" ]; then
  backup_if_exists "${LINK_DIR}/opencode"
  rm -f "${LINK_DIR}/opencode"
fi
ln -s "$BREW_BIN" "${LINK_DIR}/opencode"

# Rebrand: sempre no arquivo real, nunca no link simbólico.
REBRAND="${REPO_ROOT}/share/coded/rebrand.py"
BIN_TARGET="$(python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$BREW_BIN")"
if python3 "$REBRAND" --check "$BIN_TARGET" >/dev/null 2>&1; then
  log "Rebrand já presente no binário do Homebrew."
else
  backup_if_exists "$BIN_TARGET"
  python3 "$REBRAND" "$BIN_TARGET"
fi

# 3. Token de propriedade do CODE (gerado no aparelho; nunca versionado).
TOKEN_FILE="${TARGET_HOME}/.config/opencode/.coded-token"
if [ ! -f "$TOKEN_FILE" ]; then
  mkdir -p "$(dirname "$TOKEN_FILE")"
  ( umask 077; python3 -c 'import secrets; print(secrets.token_hex(16))' > "$TOKEN_FILE" )
  chmod 600 "$TOKEN_FILE"
  log "Token do CODE gerado em ${TOKEN_FILE} (600)."
fi

# 4. Wrappers e utilitários.
for name in coded coded-preserve coded-update coded-unlock coded-id coded-data; do
  install_exec "${REPO_ROOT}/bin/${name}" "${LOCAL_BIN}/${name}"
done
install_file "$REBRAND" "${STATE_DIR}/rebrand.py"
install_file "${REPO_ROOT}/VERSION" "${STATE_DIR}/VERSION"

# 5. Configuração do OpenCode (agents, commands, plugins, skills, tema).
install_tree "${REPO_ROOT}/config" "${TARGET_HOME}/.config"

# 6. Documentação local.
install_tree "${REPO_ROOT}/docs" "${TARGET_HOME}/.local/share/doc/coded-v1"

# 7. Cópia do pacote para preservação automática e registro da versão.
#    É isso que permite ao coded-preserve reaplicar o CODE após um brew upgrade.
RELEASE_LOCAL="${STATE_DIR}/release"
mkdir -p "$RELEASE_LOCAL"
SRC_REAL="$(python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$REPO_ROOT")"
RELEASE_REAL="$(python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$RELEASE_LOCAL")"
if [ "$SRC_REAL" != "$RELEASE_REAL" ]; then
  cp -a "${REPO_ROOT}/." "${RELEASE_LOCAL}/"
fi
find "$RELEASE_LOCAL" \( -name '.git' -o -name '.env' -o -name '.env.*' \
  -o -name '*.db' -o -name '*.db-*' -o -name '.coded-token' -o -name '.coded-auth' \
  -o -name '.coded-dev-license.json' -o -name 'CODE-TOKEN.txt' -o -name '*.pristine-*' \
  -o -name '*.bak-*' -o -name '__pycache__' -o -name '*.pyc' -o -name 'node_modules' \
  \) -exec rm -rf {} + 2>/dev/null || true
CURRENT="$("${LINK_DIR}/opencode" --version 2>&1 | head -1)"
printf '%s\n' "$CURRENT" > "${STATE_DIR}/.opencode-version"

# 8. PATH (zsh é o shell padrão no macOS).
case ":${PATH}:" in
  *":${LOCAL_BIN}:"*) ;;
  *)
    if confirm "Adicionar ~/.local/bin ao PATH no ~/.zshrc?"; then
      [ -f "${TARGET_HOME}/.zshrc" ] || : > "${TARGET_HOME}/.zshrc"
      if ! grep -q '\.local/bin' "${TARGET_HOME}/.zshrc"; then
        printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "${TARGET_HOME}/.zshrc"
        log "PATH atualizado em ~/.zshrc."
      fi
    fi
    ;;
esac

log ""
log "==> Verificação"
"${LINK_DIR}/opencode" --version || true
"${LOCAL_BIN}/coded" --version || true
"${LOCAL_BIN}/coded-id" 2>/dev/null || true
python3 "${STATE_DIR}/rebrand.py" --check "$BIN_TARGET" || true
log "Versão registrada do OpenCode: $(cat "${STATE_DIR}/.opencode-version")"
log "Pacote local para preservação: ${RELEASE_LOCAL}"
log "Reinicie o OpenCode/TUI para aplicar o rebrand e as configurações."
log "Concluído."

#!/usr/bin/env bash
# CODE para MacBook — reempacota a instalação local para a pasta do repositório.
# NÃO modifica os arquivos instalados: apenas copia para a pasta de release.
# Nunca versiona segredos, estado pessoal ou dependências de terceiros.
set -euo pipefail

HOME_DIR="${HOME:-/Users/gabriel-137}"
CONFIG="${HOME_DIR}/.config/opencode"
STATE="${HOME_DIR}/.local/share/coded"
OUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Padrões que NUNCA entram no pacote público.
EXCLUDES=(
  -name '.git' -o -name '.env' -o -name '.env.*'
  -o -name '*.db' -o -name '*.db-*' -o -name '*.sqlite*'
  -o -name '.coded-token' -o -name '.coded-auth' -o -name 'CODE-TOKEN.txt'
  -o -name '*.log' -o -name '*.bak' -o -name '*.bak-*' -o -name '*.pristine-*'
  -o -name '__pycache__' -o -name '*.pyc'
  -o -name 'memory' -o -name 'pentest'
  -o -name 'elevenlabs-python' -o -name 'animation-skills'
  -o -name 'coded-virus-report.json' -o -name 'service.json'
  -o -name 'hydra.restore' -o -name '*.restore'
)

copy_tree() {
  local src="$1" dst="$2"
  [ -e "$src" ] || return 0
  mkdir -p "$dst"
  find "$src" -mindepth 1 \( "${EXCLUDES[@]}" \) -prune -o -print0 \
    | while IFS= read -r -d '' item; do
        rel="${item#${src}/}"
        if [ -d "$item" ]; then
          mkdir -p "${dst}/${rel}"
        else
          mkdir -p "${dst}/$(dirname "$rel")"
          cp -a "$item" "${dst}/${rel}"
        fi
      done
}

echo "[package] sincronizando executáveis do CODE"
mkdir -p "${OUT}/bin"
for name in coded coded-preserve coded-update coded-unlock coded-id coded-data; do
  [ -f "${HOME_DIR}/.local/bin/${name}" ] && cp -a "${HOME_DIR}/.local/bin/${name}" "${OUT}/bin/${name}"
done

echo "[package] sincronizando agents/commands/themes do instalado"
copy_tree "${CONFIG}/agents" "${OUT}/config/opencode/agents"
copy_tree "${CONFIG}/commands" "${OUT}/config/opencode/commands"
copy_tree "${CONFIG}/themes" "${OUT}/config/opencode/themes"

echo "[package] rebrand.py e VERSION do instalado"
copy_tree "${STATE}/rebrand.py" "${OUT}/share/coded/rebrand.py"
[ -f "${STATE}/VERSION" ] && cp -a "${STATE}/VERSION" "${OUT}/VERSION"

echo "[package] limpeza final de segredos"
find "$OUT" \( \
  -name '.env' -o -name '.env.*' -o -name '*.db' -o -name '*.db-*' -o -name '*.sqlite*' \
  -o -name '.coded-token' -o -name '.coded-auth' -o -name 'CODE-TOKEN.txt' \
  -o -name '*.pristine-*' -o -name '*.bak-*' -o -name '*.log' \
  -o -name 'memory' -o -name 'pentest' \
  \) -print -exec rm -rf {} + 2>/dev/null || true

echo "[package] concluído em $OUT"

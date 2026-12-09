#!/usr/bin/env bash
# Spouští se jednou při vytvoření Codespace. Instaluje nástroje a pluginy pro Power Platform.
# Každý krok je samostatný: když jeden selže, ostatní proběhnou a na konci je souhrn.

set -u
LOG=/tmp/post-create.log
: > "$LOG"
FAILED=()

krok() {
  local nazev="$1"; shift
  echo "▶ $nazev"
  if "$@" >>"$LOG" 2>&1; then
    echo "  ✓ hotovo"
  else
    echo "  ✗ selhalo (detail v $LOG)"
    FAILED+=("$nazev")
  fi
}

export PATH="$PATH:$HOME/.dotnet/tools"
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"

# Klíčenka pro ukládání tokenů (bez ní pa auth login na Linuxu skončí chybou GnomeKeyringError)
krok "Klíčenka pro přihlašovací tokeny" \
  bash -c 'sudo apt-get update -q && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q gnome-keyring libsecret-1-0 libsecret-tools dbus-x11'
grep -q 'scripts/keyring.sh' "$HOME/.bashrc" 2>/dev/null || echo "source \"$REPO_DIR/scripts/keyring.sh\"" >> "$HOME/.bashrc"
# shellcheck disable=SC1091
source "$REPO_DIR/scripts/keyring.sh"

krok "Power Platform CLI (pac)" \
  bash -c 'dotnet tool install --global Microsoft.PowerApps.CLI.Tool || dotnet tool update --global Microsoft.PowerApps.CLI.Tool'

krok "Power Apps CLI pro code apps (pa)" \
  npm install -g @microsoft/power-apps-cli

krok "Claude Code" \
  npm install -g @anthropic-ai/claude-code

krok "Prohlížeč Chrome pro Playwright (model-driven apps, Power Pages)" \
  bash -c 'npx -y playwright install --with-deps chrome'

# Pluginy z jiných rep (např. dataverse) Claude Code klonuje přes SSH. V Codespaces chybí klíč,
# proto přesměrujeme SSH adresy GitHubu na HTTPS.
git config --global url."https://github.com/".insteadOf "git@github.com:"
git config --global --add url."https://github.com/".insteadOf "ssh://git@github.com/"

krok "Marketplace pluginů Power Platform" \
  claude plugin marketplace add microsoft/power-platform-skills

for plugin in power-automate code-apps-preview model-apps canvas-apps power-pages dataverse; do
  krok "Plugin $plugin" \
    claude plugin install "$plugin@power-platform-skills" --scope user
done

# Bash: dotnet tools v PATH i v novém terminálu
grep -q '.dotnet/tools' "$HOME/.bashrc" 2>/dev/null || echo 'export PATH="$PATH:$HOME/.dotnet/tools"' >> "$HOME/.bashrc"

echo
if [ ${#FAILED[@]} -eq 0 ]; then
  echo "✅ Prostředí je připravené. Další krok: bash scripts/prihlaseni.sh"
else
  echo "⚠️  Nepovedlo se: ${FAILED[*]}"
  echo "   Zkus znovu: bash .devcontainer/post-create.sh   (detail v $LOG)"
fi

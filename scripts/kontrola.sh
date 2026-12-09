#!/usr/bin/env bash
# Kontrola prostředí: nástroje, přihlášení, pluginy. S --kratce vypíše jen jednořádkový stav.

set -u
cd "$(dirname "$0")/.." || exit 1
export PATH="$PATH:$HOME/.dotnet/tools"
# shellcheck disable=SC1091
source scripts/keyring.sh
[ -f prostredi.env ] && source prostredi.env

OK=0; CHYBA=0
ano() { echo "  ✓ $1"; OK=$((OK+1)); }
ne()  { echo "  ✗ $1"; CHYBA=$((CHYBA+1)); }

zkontroluj() {
  echo "Nástroje"
  command -v pac    >/dev/null && ano "pac"            || ne "pac chybí (bash .devcontainer/post-create.sh)"
  command -v az     >/dev/null && ano "az"             || ne "az chybí"
  command -v pa     >/dev/null && ano "pa (code apps)" || ne "pa chybí"
  command -v claude >/dev/null && ano "claude"         || ne "claude chybí"
  timeout 30 dotnet --list-sdks 2>/dev/null | grep -q '^10\.' && ano ".NET 10 (canvas apps)" || ne ".NET 10 chybí"

  echo "Přihlášení"
  timeout 30 pac org who </dev/null >/dev/null 2>&1 && ano "pac: $(timeout 30 pac org who </dev/null 2>/dev/null | grep -iE 'Org(anization)? ?(Friendly)? ?Name|Friendly Name' | head -1 | sed 's/.*: *//')" \
                               || ne "pac nepřihlášen (bash scripts/prihlaseni.sh)"
  if timeout 30 az account show </dev/null >/dev/null 2>&1; then
    ano "az: $(timeout 30 az account show --query user.name -o tsv 2>/dev/null)"
    if [ -n "${PP_ENVIRONMENT_URL:-}" ]; then
      timeout 60 az account get-access-token --resource "$PP_ENVIRONMENT_URL" --query expiresOn -o tsv >/dev/null 2>&1 \
        && ano "az má přístup do Dataverse" || ne "az nemá token pro $PP_ENVIRONMENT_URL"
    fi
    timeout 60 az account get-access-token --resource https://service.flow.microsoft.com --query expiresOn -o tsv >/dev/null 2>&1 \
      && ano "az má přístup do Power Automate" || ne "az nemá token pro Power Automate"
  else
    ne "az nepřihlášen"
  fi
  timeout 30 pa auth status </dev/null 2>/dev/null | grep -qi '@' && ano "pa přihlášen" || ne "pa nepřihlášen (code apps)"

  echo "Pluginy Claude Code"
  local seznam; seznam=$(timeout 60 claude plugin list </dev/null 2>/dev/null)
  for p in power-automate code-apps-preview model-apps canvas-apps power-pages dataverse; do
    echo "$seznam" | grep -q "$p@power-platform-skills" && ano "$p" || ne "$p chybí"
  done
}

if [ "${1:-}" = "--kratce" ]; then
  zkontroluj >/dev/null 2>&1
  if [ $CHYBA -eq 0 ]; then echo "✅ Vše připraveno. Spusť: claude"
  else echo "ℹ️  Chybí $CHYBA věcí. Nejdřív spusť: bash scripts/prihlaseni.sh  (podrobně: bash scripts/kontrola.sh)"; fi
else
  zkontroluj
  echo; echo "V pořádku: $OK   Chybí: $CHYBA"
fi

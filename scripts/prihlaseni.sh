#!/usr/bin/env bash
# Přihlášení do Power Platform. Všechna přihlášení jdou přes "device code":
# skript ukáže odkaz a kód, ty je zadáš v prohlížeči a přihlásíš se účtem z demo prostředí.
#
# Adresu prostředí lze předvyplnit v souboru prostredi.env (PP_ENVIRONMENT_URL, PP_TENANT_ID).

set -u
cd "$(dirname "$0")/.." || exit 1
export PATH="$PATH:$HOME/.dotnet/tools"
# shellcheck disable=SC1091
source scripts/keyring.sh
if [ -f prostredi.env ]; then source prostredi.env
elif [ -f prostredi.env.example ]; then source prostredi.env.example; fi

PP_ENVIRONMENT_URL="${PP_ENVIRONMENT_URL:-}"
case "$PP_ENVIRONMENT_URL" in *org00000000*) PP_ENVIRONMENT_URL="" ;; esac
PP_TENANT_ID="${PP_TENANT_ID:-}"

nadpis() { echo; echo "━━━ $1 ━━━"; }

nadpis "Prostředí Power Platform"
if [ -z "$PP_ENVIRONMENT_URL" ]; then
  echo "Zadej adresu prostředí (najdeš ji v Power Platform admin centru nebo v Power Apps"
  echo "→ ozubené kolo → Podrobnosti relace → Instance url), např. https://org1234.crm4.dynamics.com"
  read -r -p "Adresa prostředí: " PP_ENVIRONMENT_URL
fi
PP_ENVIRONMENT_URL="${PP_ENVIRONMENT_URL%/}"
echo "Použiju: $PP_ENVIRONMENT_URL"

PP_ACCOUNT="${PP_ACCOUNT:-}"
if [ -z "$PP_ACCOUNT" ]; then
  echo
  echo "Zadej přihlašovací e-mail účtu z demo prostředí (např. LabAdmin1@M365x12345678.OnMicrosoft.com)."
  read -r -p "E-mail demo účtu: " PP_ACCOUNT
fi
PP_TENANT="${PP_ACCOUNT#*@}"
echo "Tenant: $PP_TENANT"

nadpis "Odhlášení starých účtů"
echo "Aby agent nepracoval pod jiným účtem (třeba firemním), smažu dřívější přihlášení."
echo "  … pac";  timeout 60 pac auth clear </dev/null >/dev/null 2>&1
rm -f "$HOME"/.local/share/Microsoft/PowerAppsCli/tokencache* "$HOME"/.local/share/Microsoft/PowerAppsCli/authprofiles*.json 2>/dev/null
echo "  ✓ pac"
echo "  … az (první spuštění může trvat až minutu)"
timeout 90 az logout </dev/null >/dev/null 2>&1; timeout 60 az account clear </dev/null >/dev/null 2>&1; echo "  ✓ az"
echo "  … pa";   timeout 60 pa auth logout --non-interactive </dev/null >/dev/null 2>&1; echo "  ✓ pa"

nadpis "1/3 Power Platform CLI (pac)"
echo "Otevři odkaz, zadej kód a přihlas se účtem $PP_ACCOUNT."
echo "Tip: použij běžné (ne anonymní) okno v profilu prohlížeče bez firemního účtu."
pac auth create --deviceCode || { echo "✗ Přihlášení pac selhalo."; exit 1; }
pac env select --environment "$PP_ENVIRONMENT_URL" || { echo "✗ Prostředí $PP_ENVIRONMENT_URL se nepodařilo vybrat. Patří k účtu $PP_ACCOUNT?"; exit 1; }

ENV_ID=$(timeout 60 pac org who </dev/null 2>/dev/null | grep -iE "Environment ?ID" | head -1 | sed -E 's/.*:[[:space:]]*//' | tr -d '[:space:]')
if [ -z "$PP_TENANT_ID" ]; then
  PP_TENANT_ID=$(timeout 60 pac org who </dev/null 2>/dev/null | grep -iE "Tenant ?ID" | head -1 | grep -oE "[0-9a-f]{8}-[0-9a-f-]{27}")
fi
echo "Environment ID: ${ENV_ID:-nezjištěno}   Tenant ID: ${PP_TENANT_ID:-nezjištěno}"

nadpis "2/3 Azure CLI (az)"
echo "Pluginy přes az čtou Dataverse a Power Automate. Předplatné Azure není potřeba."
TENANT_ARG=(--tenant "${PP_TENANT_ID:-$PP_TENANT}")
az config set core.login_experience_v2=off --only-show-errors >/dev/null 2>&1
az login --use-device-code --allow-no-subscriptions "${TENANT_ARG[@]}" --output none || { echo "✗ Přihlášení az selhalo."; exit 1; }

nadpis "3/3 Power Apps CLI pro code apps (pa)"
ENV_ARG=()
[ -n "${ENV_ID:-}" ] && ENV_ARG=(--environment-id "$ENV_ID")
pa auth login --device-code --account "$PP_ACCOUNT" "${ENV_ARG[@]}" || echo "⚠️  pa se nepřihlásil. Code apps zatím nepůjdou, ostatní ano."

# Uložit pro další spuštění a pro agenta
cat > prostredi.env <<EOF
PP_ENVIRONMENT_URL="$PP_ENVIRONMENT_URL"
PP_ENVIRONMENT_ID="${ENV_ID:-}"
PP_TENANT_ID="${PP_TENANT_ID:-}"
PP_ACCOUNT="$PP_ACCOUNT"
EOF

nadpis "Kontrola"
bash scripts/kontrola.sh

echo
echo "Hotovo. Spusť agenta příkazem:  claude"
echo "Při prvním spuštění Claude Code tě požádá o přihlášení k účtu Claude (odkaz + kód)."

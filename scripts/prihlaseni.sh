#!/usr/bin/env bash
# Přihlášení do Power Platform. Všechna přihlášení jdou přes "device code":
# skript ukáže odkaz a kód, ty je zadáš v prohlížeči a přihlásíš se účtem z demo prostředí.
#
# Prostředí se vybere samo: Training<číslo> podle čísla v demo účtu (např. user5@ → Training5),
# případně jediné Training prostředí, ke kterému má účet přístup. Jinak skript nabídne výběr.
# Vynutit konkrétní prostředí jde v prostredi.env (PP_ENVIRONMENT_URL).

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

nadpis "Výběr prostředí"
if [ -z "$PP_ENVIRONMENT_URL" ]; then
  echo "Hledám tvoje Training prostředí (může trvat až minutu)…"
  mapfile -t _radky < <(timeout 120 pac env list --filter Training </dev/null 2>/dev/null | grep -E 'https://[^ ]+\.dynamics\.com')
  _cislo=$(printf '%s' "${PP_ACCOUNT%%@*}" | grep -oE '[0-9]+$')
  if [ -n "$_cislo" ]; then
    for _r in "${_radky[@]}"; do
      if printf '%s' "$_r" | grep -qiE "Training ?0*${_cislo}([^0-9]|$)"; then
        PP_ENVIRONMENT_URL=$(printf '%s' "$_r" | grep -oE 'https://[^ ]+\.dynamics\.com'); break
      fi
    done
  fi
  if [ -z "$PP_ENVIRONMENT_URL" ] && [ "${#_radky[@]}" -eq 1 ]; then
    PP_ENVIRONMENT_URL=$(printf '%s' "${_radky[0]}" | grep -oE 'https://[^ ]+\.dynamics\.com')
  fi
  if [ -z "$PP_ENVIRONMENT_URL" ] && [ "${#_radky[@]}" -gt 1 ]; then
    echo "Našel jsem víc Training prostředí. Vyber svoje:"
    _i=1; for _r in "${_radky[@]}"; do echo "  $_i) $(printf '%s' "$_r" | tr -s ' ' | cut -c1-110)"; _i=$((_i+1)); done
    read -r -p "Číslo: " _volba
    PP_ENVIRONMENT_URL=$(printf '%s' "${_radky[$((_volba-1))]:-}" | grep -oE 'https://[^ ]+\.dynamics\.com')
  fi
  if [ -z "$PP_ENVIRONMENT_URL" ]; then
    echo "Training prostředí jsem nenašel. Zadej adresu prostředí ručně (Power Apps → ozubené kolo →"
    echo "Podrobnosti relace → Instance url), např. https://org1234.crm4.dynamics.com"
    read -r -p "Adresa prostředí: " PP_ENVIRONMENT_URL
  fi
fi
PP_ENVIRONMENT_URL="${PP_ENVIRONMENT_URL%/}"
pac env select --environment "$PP_ENVIRONMENT_URL" || { echo "✗ Prostředí $PP_ENVIRONMENT_URL se nepodařilo vybrat. Patří k účtu $PP_ACCOUNT?"; exit 1; }
PP_ENVIRONMENT_NAME=$(timeout 60 pac org who </dev/null 2>/dev/null | grep -iE "Friendly Name|Connected to" | head -1 | sed -E 's/.*(:|\.\.\.)[[:space:]]*//')
echo "✓ Prostředí: ${PP_ENVIRONMENT_NAME:-?} ($PP_ENVIRONMENT_URL)"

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
PP_ENVIRONMENT_NAME="${PP_ENVIRONMENT_NAME:-}"
PP_ENVIRONMENT_ID="${ENV_ID:-}"
PP_TENANT_ID="${PP_TENANT_ID:-}"
PP_ACCOUNT="$PP_ACCOUNT"
EOF

nadpis "Kontrola"
bash scripts/kontrola.sh

echo
echo "Hotovo. Otevři chat s agentem: oranžová ikona ✳ vpravo nahoře nad souborem."
echo "Při prvním otevření tě Claude Code požádá o přihlášení k účtu Claude."

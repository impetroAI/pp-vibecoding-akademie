#!/usr/bin/env bash
# Pro lektora/admina: hromadně zapne Power Apps code apps ve všech prostředích Training*.
# Používá Power Platform API (Environment Management Settings) s tokenem z az.
# Účet přihlášený v az musí být Power Platform admin (nebo admin každého prostředí).
#
#   bash scripts/admin-zapnout-code-apps.sh              # jen ukáže, co by změnil
#   bash scripts/admin-zapnout-code-apps.sh --provest    # opravdu zapne
#   FILTR=Training bash scripts/...                      # jiný filtr názvu prostředí

set -u
cd "$(dirname "$0")/.." || exit 1
export PATH="$PATH:$HOME/.dotnet/tools"
# shellcheck disable=SC1091
source scripts/keyring.sh

PROVEST=0; [ "${1:-}" = "--provest" ] && PROVEST=1
FILTR="${FILTR:-Training}"
API="https://api.powerplatform.com/environmentmanagement/environments"
VER="api-version=2022-03-01-preview"

echo "▶ Token pro Power Platform API (az)…"
TOKEN=$(timeout 90 az account get-access-token --resource https://api.powerplatform.com --query accessToken -o tsv 2>/tmp/pp-token.err)
if [ -z "$TOKEN" ]; then echo "✗ Token se nepodařilo získat:"; cat /tmp/pp-token.err; exit 1; fi

echo "▶ Hledám prostředí obsahující „$FILTR“ (pac env list)…"
mapfile -t RADKY < <(timeout 120 pac env list --filter "$FILTR" </dev/null 2>/dev/null | grep -E '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}')
if [ ${#RADKY[@]} -eq 0 ]; then echo "✗ Žádné prostředí nenalezeno."; exit 1; fi

ENV_IDS=(); ENV_NAMES=()
for r in "${RADKY[@]}"; do
  ENV_IDS+=("$(printf '%s' "$r" | grep -oE '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' | head -1)")
  ENV_NAMES+=("$(printf '%s' "$r" | sed -E 's/^[[:space:]*]+//' | awk '{print $1}')")
done
echo "  Nalezeno ${#ENV_IDS[@]}: ${ENV_NAMES[*]}"

nastaveni() { curl -s -H "Authorization: Bearer $TOKEN" "$API/$1/settings?$VER"; }

# Název nastavení pro zapnutí code apps zjistíme z API (hledáme klíč s "CodeApp", mimo CSP).
echo "▶ Zjišťuji název nastavení pro code apps…"
KLIC="${KLIC:-}"
if [ -z "$KLIC" ]; then
  for id in "${ENV_IDS[@]}"; do
    KLIC=$(nastaveni "$id" | python3 -c '
import json,sys
try: d=json.load(sys.stdin)
except Exception: sys.exit()
found=set()
def walk(o):
    if isinstance(o,dict):
        for k,v in o.items():
            kl=k.lower()
            if "codeapp" in kl and "csp" not in kl and isinstance(v,(bool,str)): found.add(k)
            walk(v)
    elif isinstance(o,list):
        for x in o: walk(x)
walk(d)
pref=[k for k in found if "enable" in k.lower() or "allow" in k.lower()]
print((pref or sorted(found) or [""])[0])')
    [ -n "$KLIC" ] && break
  done
fi
if [ -z "$KLIC" ]; then
  echo "✗ Název nastavení jsem v API nenašel."
  echo "  Zapni code apps ručně v jednom prostředí (admin centrum → Settings → Product → Features)"
  echo "  a spusť skript znovu – název se pak objeví. Nebo ho zadej: KLIC=<název> bash $0"
  echo "  Výpis nastavení prvního prostředí (hledej klíč s CodeApp):"
  nastaveni "${ENV_IDS[0]}" | python3 -m json.tool 2>/dev/null | grep -i codeapp
  exit 1
fi
echo "  Nastavení: $KLIC"

echo
for i in "${!ENV_IDS[@]}"; do
  id="${ENV_IDS[$i]}"; jm="${ENV_NAMES[$i]}"
  ted=$(nastaveni "$id" | python3 -c "
import json,sys
k='$KLIC'
try: d=json.load(sys.stdin)
except Exception: print('?'); sys.exit()
def walk(o):
    if isinstance(o,dict):
        if k in o: print(o[k]); sys.exit()
        for v in o.values(): walk(v)
    elif isinstance(o,list):
        for x in o: walk(x)
walk(d); print('nenastaveno')")
  if [ "$ted" = "True" ] || [ "$ted" = "true" ]; then echo "  ✓ $jm: už zapnuto"; continue; fi
  if [ $PROVEST -eq 0 ]; then echo "  • $jm: teď $ted → zapnu (zkušební běh)"; continue; fi
  kod=$(curl -s -o /tmp/pp-patch.out -w '%{http_code}' -X PATCH -H "Authorization: Bearer $TOKEN" \
        -H "Content-Type: application/json" -d "{\"$KLIC\": true}" "$API/$id/settings?$VER")
  if [ "$kod" -ge 200 ] && [ "$kod" -lt 300 ]; then echo "  ✓ $jm: zapnuto"
  else echo "  ✗ $jm: chyba $kod $(head -c 300 /tmp/pp-patch.out)"; fi
done

[ $PROVEST -eq 0 ] && echo && echo "Zkušební běh. Pro skutečné zapnutí: bash $0 --provest"

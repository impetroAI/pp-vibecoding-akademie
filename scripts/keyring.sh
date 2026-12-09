# shellcheck shell=bash
# Načítá se z ~/.bashrc (source). V kontejneru bez desktopu spustí D-Bus a odemčenou
# klíčenku GNOME, aby si přihlašovací nástroje (pa, MSAL) mohly bezpečně uložit tokeny.
# Jedna klíčenka pro všechny terminály: adresa D-Bus je uložená v ~/.cache/pp-dbus.env.

_pp_dbus_file="$HOME/.cache/pp-dbus.env"
mkdir -p "$HOME/.cache"

if [ -f "$_pp_dbus_file" ]; then
  # shellcheck disable=SC1090
  . "$_pp_dbus_file"
fi

if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ] || ! kill -0 "${DBUS_SESSION_BUS_PID:-0}" 2>/dev/null; then
  if command -v dbus-launch >/dev/null 2>&1 && command -v gnome-keyring-daemon >/dev/null 2>&1; then
    timeout 10 dbus-launch --sh-syntax </dev/null | grep -v '^echo' > "$_pp_dbus_file"
    # shellcheck disable=SC1090
    . "$_pp_dbus_file"
    # Heslo jen odemyká klíčenku uvnitř tohoto kontejneru, není to žádné přihlašovací heslo.
    printf 'codespace' | timeout 10 gnome-keyring-daemon --replace --unlock --components=secrets >/dev/null 2>&1
  fi
fi
export DBUS_SESSION_BUS_ADDRESS DBUS_SESSION_BUS_PID
unset _pp_dbus_file

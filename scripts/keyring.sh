# shellcheck shell=bash
# Načítá se z ~/.bashrc (source). V kontejneru bez desktopu spustí D-Bus a odemčenou
# klíčenku GNOME, aby si přihlašovací nástroje (pa, pac, MSAL) mohly uložit tokeny.
# Jedna klíčenka pro všechny terminály: adresa D-Bus je uložená v ~/.cache/pp-dbus.env.
#
# Klíčenka běží vždy BEZ grafické plochy (DISPLAY), jinak by se mohla ptát na heslo
# v okně na virtuální ploše, které nikdo nevidí, a přihlašování by zamrzlo.

_pp_dbus_file="$HOME/.cache/pp-dbus.env"
_pp_pw='codespace'   # jen odemyká klíčenku uvnitř tohoto kontejneru, není to přihlašovací heslo
mkdir -p "$HOME/.cache"

_pp_keyring_ok() {
  command -v secret-tool >/dev/null 2>&1 || return 0
  printf 'ok' | timeout 5 env -u DISPLAY secret-tool store --label=pp-kontrola pp kontrola >/dev/null 2>&1
}

_pp_keyring_start() {
  pkill -u "$(id -u)" -f gnome-keyring-daemon >/dev/null 2>&1
  timeout 10 env -u DISPLAY dbus-launch --sh-syntax </dev/null | grep -v '^echo' > "$_pp_dbus_file"
  # shellcheck disable=SC1090
  . "$_pp_dbus_file"
  export DBUS_SESSION_BUS_ADDRESS DBUS_SESSION_BUS_PID
  printf '%s' "$_pp_pw" | timeout 10 env -u DISPLAY gnome-keyring-daemon --replace --unlock --components=secrets >/dev/null 2>&1
  sleep 1
}

if command -v dbus-launch >/dev/null 2>&1 && command -v gnome-keyring-daemon >/dev/null 2>&1; then
  if [ -f "$_pp_dbus_file" ]; then
    # shellcheck disable=SC1090
    . "$_pp_dbus_file"
    export DBUS_SESSION_BUS_ADDRESS DBUS_SESSION_BUS_PID
  fi

  if ! kill -0 "${DBUS_SESSION_BUS_PID:-0}" 2>/dev/null || ! _pp_keyring_ok; then
    _pp_keyring_start
    if ! _pp_keyring_ok; then
      # Poškozená nebo zamčená klíčenka: začít načisto (smaže jen uložené tokeny v kontejneru)
      rm -f "$HOME"/.local/share/keyrings/*.keyring
      _pp_keyring_start
    fi
  fi
fi

unset _pp_dbus_file _pp_pw
unset -f _pp_keyring_ok _pp_keyring_start

#!/usr/bin/env bash
# Otevře odkaz v Chromu na virtuální ploše kontejneru (port 6080, heslo vscode).
# Používá se pro přihlášení v prohlížeči, když device code nejde: návrat na localhost
# po přihlášení pak skončí uvnitř kontejneru, kam patří.
export DISPLAY="${DISPLAY:-:1}"
nohup google-chrome --no-sandbox --no-first-run --no-default-browser-check \
  --user-data-dir="$HOME/.cache/pp-chrome" "$@" >/dev/null 2>&1 &

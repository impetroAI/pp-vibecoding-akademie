# Vibecoding v Power Platform – AI Akademie

Postavíš aplikaci nebo flow v Power Platform tím, že AI agentovi (Claude Code) popíšeš, co chceš. Vše běží v prohlížeči. Do počítače nic neinstaluješ.

## Co potřebuješ

- **GitHub účet** (stačí zdarma)
- **Účet Claude** s Claude Code (Pro, Max, Team nebo Enterprise)
- **Účet v demo prostředí Microsoftu** (dá lektor)
- Prohlížeč Edge nebo Chrome

## 1. Otevři Codespace (5–8 minut při prvním spuštění)

- Na stránce repozitáře klikni na **Code → Codespaces → Create codespace on main**.
- Počkej, až doběhne instalace. V terminálu dole uvidíš souhrn s ✓.
- Když něco selže, spusť znovu: `bash .devcontainer/post-create.sh`

## 2. Přihlas se do Power Platform (3 minuty)

V terminálu spusť:

```bash
bash scripts/prihlaseni.sh
```

- Skript se zeptá na e-mail tvého demo účtu (dostaneš od lektora).
- Svoje prostředí **Training<číslo>** si najde sám podle čísla v účtu. Když jich vidí víc, nabídne výběr.
- Pak se třikrát zastaví s kódem k přihlášení. Pokaždé:
  - klikni na odkaz,
  - zadej kód,
  - zvol **Použít jiný účet** a zadej účet z demo prostředí (např. `facilitator@…onmicrosoft.com`), ne firemní,
  - když se Microsoft zeptá na typ účtu, vyber **Pracovní nebo školní účet**,
  - celé přihlášení projdi v jednom tahu bez tlačítka Zpět (jinak chyba AADSTS90100 – pak jen zadej kód znovu).
- Na konci uvidíš kontrolu. Všechno má mít ✓.

## 3. Otevři chat s agentem

- Vpravo nahoře nad otevřeným souborem klikni na oranžovou ikonu **✳** (Claude Code). Otevře se chatovací okno.
  - Případně: levá lišta → ikona **✳** → **New session**.
- Při prvním otevření se přihlas ke svému účtu Claude (odkaz → Authorize → kód zpět do okna).
- Začni zahřívacím testem z `prompty/00-zahrivaci-test.md`: zkopíruj text do chatu a odešli.
- Když agent požádá o povolení spustit příkaz (`pac`, `az`, `pa`), potvrď ho.

> **Agenta měj spuštěného jen jednou.** Pracuj jen v chatovacím okně a v terminálu `claude` nespouštěj.
> Nástroj pro canvas aplikace může v Codespace běžet jen jednou. Druhá instance (terminál nebo druhý chat) se k aplikaci nepřipojí.
> Když se canvas nepřipojuje: zavři ostatní sezení agenta (v terminálu 2× Ctrl+C), pak v chatu napiš `/mcp` → **canvas-authoring** → **Reconnect**.

## 4. Pracuj s agentem

- Hotová zadání jsou ve složce `prompty/`. Vždy přepiš `[iniciály]`.
- Agent se řídí pravidly v `CLAUDE.md`: mluví česky, před každou změnou se zeptá a vše pojmenuje tvými iniciálami.

## Když něco nejde

| Problém | Řešení |
|---|---|
| Chybí nástroj nebo plugin | `bash scripts/kontrola.sh`, pak `bash .devcontainer/post-create.sh` |
| Vypršelo přihlášení | `bash scripts/prihlaseni.sh` |
| Agent chce přihlášení v prohlížeči a nic se neotevře | Záložka **Ports** → port **6080** → ikona glóbu. Otevře se virtuální plocha (heslo `vscode`) a přihlášení dokončíš tam. |
| Flow potřebuje připojení k SharePointu, Outlooku nebo Teams | Založ ho ručně: make.powerautomate.com → Připojení → Nové připojení |
| Agent se nepřipojí k canvas aplikaci | Ve Studiu: Settings → Updates → New → hledat „coauthor“ → Coauthoring **On** → uložit. Záložku Studia nech otevřenou. |
| Agent píše, že něco nejde kvůli licenci | Řekni to lektorovi. Demo prostředí nemusí mít všechny funkce. |

## Úspora nákladů

- Po skončení Codespace zastav: **Code → Codespaces → … → Stop codespace**. Neaktivní se zastaví sám po 30 minutách.
- Osobní GitHub účet má zdarma 120 core-hodin měsíčně, to je 60 hodin práce.

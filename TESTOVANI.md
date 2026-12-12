# Testovací protokol (lektor)

Cíl: ověřit celou cestu účastníka v demo prostředí STRABAG před Modulem 3. Počítej s 60–90 minutami. Výsledek zapiš do sloupce Výsledek (✓ / ✗ / poznámka).

## A. Codespace a instalace

| # | Krok | Očekávání | Výsledek |
|---|---|---|---|
| A1 | Code → Codespaces → Create codespace | Kontejner se postaví do ~8 min | |
| A2 | Souhrn post-create v terminálu | Všechny kroky ✓ | |
| A3 | `bash scripts/kontrola.sh` | Nástroje a pluginy ✓, přihlášení ✗ (zatím) | |
| A4 | Zaznamenej dobu prvního spuštění | Pro plánování agendy | |

## B. Přihlášení do demo tenantu

| # | Krok | Riziko | Výsledek |
|---|---|---|---|
| B1 | `bash scripts/prihlaseni.sh`, krok pac | Conditional Access může device code blokovat | |
| B2 | Krok az (`--allow-no-subscriptions`) | Totéž | |
| B3 | Krok pa (code apps) | Totéž | |
| B4 | Kontrola: az token pro Dataverse a Power Automate | Bez tokenu nefungují pluginy model-apps a power-automate | |
| B5 | `claude` → přihlášení k účtu Claude | Odkaz + kód, nutné zkopírovat kód zpět do terminálu | |

## C. Pluginy (každý zvlášť)

| # | Prompt | Co ověřit | Výsledek |
|---|---|---|---|
| C1 | `prompty/00` | Agent vidí účet, prostředí, pluginy | |
| C2 | `prompty/01` (flow) | Flow se založí a projde testem. **Ověřit:** jak se agent vypořádá s připojeními (ručně založená vs. přihlášení přes prohlížeč na portu 6080) | |
| C3 | `prompty/02` (code app) | Lokální náhled přes Ports, nasazení `pa app push`, odkaz funguje | |
| C4 | `prompty/03` (model-driven) | Aplikace, pohled a formulář v solution | |
| C5 | `prompty/04` (canvas) | Připojení `auth_flow: devicecode`, změny živě v Studiu | |
| C6 | Virtuální plocha: Ports → 6080 | Plocha se otevře v prohlížeči. Playwright v ní umí spustit Chrome. | |

## D. Provoz pro skupinu

| # | Otázka | Výsledek |
|---|---|---|
| D1 | Spotřeba limitu Claude za test (`/usage` v Claude Code) | |
| D2 | Spotřeba Codespaces (GitHub → Settings → Billing) | |
| D3 | Funguje to s více účastníky v jednom prostředí (konflikty názvů, solution)? | |
| D4 | Kolik účastníků zvládne lektor podporovat současně? | |

## Známá rizika (ověřit)

- **Device code login:** tenant ho může zakázat přes Conditional Access. Pak by fungovalo jen přihlášení přes virtuální plochu (port 6080).
- **Připojení v Power Automate:** plugin je zakládá přes přihlášení v prohlížeči s návratem na `localhost`.
  - V Codespaces v prohlížeči se návrat na `localhost` nedostane do kontejneru.
  - Řešení A: připojení založit ručně na webu.
  - Řešení B: přihlásit se ve virtuální ploše, kde `localhost` funguje.
- **Code apps** musí být v prostředí zapnuté a koncoví uživatelé potřebují Power Apps Premium. V demo tenantu by to mělo být.
- **Ukládání tokenů na Linuxu:** `pa` (a nejspíš i `pac` a canvas MCP) ukládá přihlášení do systémové klíčenky. Kontejner ji normálně nemá.
  - Řešení je v repu: `scripts/keyring.sh` spouští odemčenou klíčenku v každém terminálu.
  - Ověřeno v cloudovém sandboxu pro `pa`. U `pac` a canvas MCP to ověř.
  - Typická chyba: `GnomeKeyringError`.
- **Canvas apps** vyžadují .NET 10 (je v kontejneru) a otevřenou záložku Studia se zapnutým coauthoringem.

## Zjištění z testu 9. 12. 2026

- Demo tenant M365x49707661: platný účet je `facilitator@…`, účet `LabAdmin1@…` v tenantu neexistuje (zbytek starého přihlášení v prohlížeči).
- Device code funguje. Přihlásit se jde v běžném prohlížeči, kde jde vložit heslo ze správce hesel.
- Klíčenka v kontejneru se ptala na heslo v neviditelném okně a zamrazila `pac` → opraveno (`scripts/keyring.sh`).
- `az login` se nově ptá na výběr předplatného → vypnuto ve skriptu.
- Prostředí `orgdffe9e47` je výchozí (Contoso (default)), ID má tvar `Default-<tenant>`.
- Zahřívací test (prompt 00) prošel: agent vidí účet, prostředí, 6 pluginů i solutions, mluví česky a ptá se na iniciály.
- Chatovací okno rozšíření Claude Code ve VS Code funguje: vidí všechny pluginy a skills a sdílí přihlášení s terminálem. Účastníci budou pracovat v něm.
- Vestavěný chat VS Code (Copilot, „Download the Claude Agent“) je skrytý, potřeboval by licenci GitHub Copilot.
- Účastníci mají vlastní prostředí Training<číslo>. Skript ho vybere podle čísla v demo účtu (user5@ → Training5), jinak nabídne výběr. Ověřit na skutečném účtu účastníka.
- Canvas: server canvas-authoring běží v Codespace jen jednou. Souběžné sezení v terminálu a v chatu → druhé se nepřipojí. Pravidlo pro účastníky: agent jen v chatu.
- Canvas: hodně času padlo na hledání přepínače Coauthoring. Je v Settings → Updates → New (vyhledat „coauthor“), u starších verzí v Preview. Musí se zapnout pro každou aplikaci zvlášť a aplikace musí být uložená. Postup je v prompty/04, v README a v CLAUDE.md.
- Code apps: v Training1 nasazení selhalo (CodeAppOperationNotAllowedInEnvironment). Admin musí v Power Platform admin centru zapnout pro všechna Training prostředí: Environments → prostředí → Settings → Product → Features → Power Apps code apps → Enable code apps. Hromadně přes environment groups a rules. Úkol pro Kasíka.
- Hromadné zapnutí code apps: `bash scripts/admin-zapnout-code-apps.sh` (zkušební běh), pak `--provest`. Vyžaduje admin účet v az. Název nastavení v API zatím neověřen; když ho skript nenajde, zapnout ručně v jednom prostředí a spustit znovu.
- Z pluginu Superpowers (v7.x) jsme převzali jen principy do CLAUDE.md (porozumět → cesty → krátký plán → důkaz před „hotovo“ → příčina před opravou → podklad pro finále). Plugin sám neinstalujeme: je pro softwarové inženýry, zpomaloval by hackathon a jeho skills by soupeřily s pluginy Power Platform.

# SafeLight Bionic — Operations Runbook

**Doel:** de geïsoleerde SafeLight-testversie en de bewezen Bionic-verbinding starten, controleren en veilig afsluiten.  
**Systeem:** Kubuntu 26.04 / KDE Plasma, ThinkPad P16s Gen 4.  
**Laatste vastgelegde omgeving:** SafeLight 3.2.12, LM Studio Bionic 1.2.6+2, Python 3.14.4, MCP SDK 2.4.0.

## 1. Belangrijk onderscheid

Er zijn twee SafeLight-toepassingen:

- De gewone SafeLight-installatie voor normaal gebruik.
- De aparte ontwikkel-AppImage voor SafeLight Bionic-tests.

Gebruik voor Bionic-tests altijd de ontwikkel-AppImage met het geïsoleerde profiel. Start niet per ongeluk de gewone SafeLight-installatie en verwacht daar de Dev-extension terug te vinden.

**Ontwikkel-AppImage:**
`/data/Applications/SafeLight Bionic/SafeLight-Bionic.appimage`

**Geïsoleerd profiel:**
`/data/Applications/SafeLight Bionic/Profile/`

## 2. SafeLight-testversie starten via de terminal

Dit is het vastgelegde startcommando uit de oorspronkelijke geslaagde testregistratie:

```bash
XDG_CONFIG_HOME="/data/Applications/SafeLight Bionic/Profile/config" \
XDG_CACHE_HOME="/data/Applications/SafeLight Bionic/Profile/cache" \
"/data/Applications/SafeLight Bionic/SafeLight-Bionic.appimage"
```

Laat de terminal open zolang je de uitvoer van de AppImage wilt kunnen volgen. De twee XDG-variabelen zorgen ervoor dat de configuratie- en cachemappen van de testversie gescheiden blijven van de gewone SafeLight-installatie.

**Niet vervangen door een zelfbedachte `--profile`- of `--user-data-dir`-optie.** Bovenstaand commando is de gedocumenteerde en gebruikte manier.

Sluit de testversie af via SafeLight zelf wanneer je klaar bent. Controleer vóór een volgende start dat er niet al een testinstantie draait.

## 3. HTTP Bridge controleren en starten

De actieve ontwikkel-HTTP Bridge gebruikt standaard:

- Bindadres: `127.0.0.1`
- Poort: `8766`
- Script: `Development/bridge/bridge-v0.1.py`
- Python: de ontwikkel-venv in `Development/bridge/.venv/`

Ga naar de Bridge-map:

```bash
cd "/data/Applications/SafeLight Bionic/Development/bridge"
```

Controleer eerst of de Bridge al antwoordt:

```bash
curl -sS "http$(printf '\072\057\057')127.0.0.1:8766/status"
```

Verwacht een JSON-status met onder andere `"status": "online"` en versie `0.1.0`.

**Als de Bridge al antwoordt: start geen tweede exemplaar.**

Start hem alleen wanneer hij niet draait:

```bash
nohup .venv/bin/python bridge-v0.1.py > bridge-v0.1.log 2>&1 &
echo $! > bridge-v0.1.pid
```

Controleer daarna opnieuw het statusendpoint. De HTTP Bridge moet actief blijven zolang Bionic opdrachten naar SafeLight moet sturen.

## 4. SafeLight-extension activeren

In de geïsoleerde SafeLight-testversie:

1. Open **Developer Tools → Extensions → Dev**.
2. Gebruik de ontwikkelmap:
   `/data/Applications/SafeLight Bionic/Development/extension/safelight-bionic/`
3. Na een codewijziging: reload de extension-rij.
4. Open de Develop-module.
5. Controleer of het paneel **SafeLight goes Bionic** zichtbaar is.
6. Start **Start Bridge Listener**.
7. Controleer dat de listener actief is.

De extensie pollt de HTTP Bridge op poort 8766. De netwerktoegang voor deze lokale origin is eerder goedgekeurd.

De oudere **Connect / Test**-controle gebruikt de aparte testpoort 8765. Dat is niet de nieuwe MCP-commandobrug. Laat de oudere testserver op 8765 voorlopig ongemoeid.

## 5. Bionic / MCP-server

Bionic is eerder geconfigureerd met de ontwikkelomgeving. Behoud die configuratie totdat een packaged Bridge-installatie volledig getest en bewust in gebruik genomen wordt.

**Command / Python:**

```text
/data/Applications/SafeLight Bionic/Development/bridge/.venv/bin/python
```

**Argument / MCP-server:**

```text
/data/Applications/SafeLight Bionic/Development/bridge/mcp-bridge-v0.1.py
```

**Working directory:**

```text
/data/Applications/SafeLight Bionic/Development/bridge
```

MCP gebruikt stdio. Stuur geen gewone logregels naar stdout van de MCP-server.

De Bionic AppImage staat hier:

`/data/Applications/LM Studio Bionic/Bionic-1.2.6-2-linux-x64.AppImage`

Start Bionic op de gebruikelijke manier en controleer of de MCP-server **SafeLight Bionic Bridge v0.1** als gereed verschijnt.

## 6. Volgorde voor een normale testsessie

1. Controleer of poort 8766 al antwoordt.
2. Start de HTTP Bridge alleen wanneer die niet actief is.
3. Start de SafeLight-test-AppImage met het geïsoleerde profiel (commando in §2).
4. Open de Dev-extension indien die nog niet geladen is.
5. Open Develop en activeer **Start Bridge Listener**.
6. Start Bionic of controleer de bestaande MCP-verbinding.
7. Gebruik eerst `bridge_status` en daarna `safelight_ping`.
8. Voor Auto Tone: eerst preview, waarden controleren, daarna pas apply met de geretourneerde `plan_id`.

## 7. Veilig afsluiten

1. Stop verdere opdrachten in Bionic.
2. Stop de MCP-server via Bionic (of sluit Bionic af).
3. Stop de SafeLight Bridge Listener via het paneel of sluit de testversie van SafeLight.
4. De HTTP Bridge op 8766 kan blijven draaien; die is als aparte achtergrondserver gestart.

Wil je de HTTP Bridge echt stoppen, controleer eerst het PID-bestand en de procesopdracht:

```bash
cd "/data/Applications/SafeLight Bionic/Development/bridge"
cat bridge-v0.1.pid
ps -p "$(cat bridge-v0.1.pid)" -o pid=,args=
```

Controleer dat dit daadwerkelijk de ontwikkel-Bridge `bridge-v0.1.py` is. Alleen dan kun je het proces met het getoonde PID stoppen. Gebruik nooit blind een oud PID-nummer. Verwijder het PID-bestand pas nadat je bevestigd hebt dat het proces gestopt is.

## 8. Poorten — niet verwarren

| Poort | Functie | Advies |
|---|---|---|
| 8765 | Oudere HTTP-testserver en Connect / Test | Voorlopig ongemoeid laten. |
| 8766 | Actieve HTTP Bridge en de nieuwe SafeLight-listener | Huidige bewezen ontwikkelverbinding. |
| 8767 | Voorziene geïsoleerde Bridge-pakkettest | Niet voor een volledige SafeLight-end-to-end-test: de SafeLight-extensie gebruikt vast poort 8766. |

Controleer luisterende poorten:

```bash
ss -ltnp | grep -E ':8765|:8766|:8767'
```

## 9. Herstel / troubleshooting

**Bionic meldt dat de Bridge niet bereikbaar is**

- Controleer eerst `curl` naar het statusendpoint op 8766.
- Controleer daarna of SafeLight open is met het geïsoleerde profiel.
- Controleer of **Start Bridge Listener** actief is.
- Controleer of Bionic de MCP-server met de juiste Python en adapter start.

**Poort 8766 is al in gebruik**

Dat is normaal wanneer de achtergrond-Bridge al draait. Start geen tweede server. Test eerst het statusendpoint.

**Bionic ziet de MCP-server niet**

Controleer het Python-pad, het argumentpad en de working directory in de MCP-configuratie. Behoud de bestaande virtualenv; verwijder of herbouw die niet als eerste troubleshootingstap.

**Dev-extension ontbreekt**

Controleer of de geïsoleerde SafeLight-AppImage gestart is met de twee XDG-variabelen uit §2. De gewone SafeLight-installatie gebruikt een ander profiel.

## 10. Bekende veilige fallback

De bewezen ontwikkelketen is:

- SafeLight ontwikkel-AppImage met geïsoleerd profiel.
- Dev-extension uit `Development/extension/safelight-bionic/`.
- HTTP Bridge uit `Development/bridge/bridge-v0.1.py` op 8766.
- MCP-adapter uit dezelfde Bridge-map, met de bestaande `.venv`.
- Bionic MCP-configuratie naar die ontwikkelbestanden.

Vervang deze onderdelen niet door de nieuwe installer of systemd-service zolang de geïsoleerde pakketinstallatie en updateprocedure nog niet volledig getest zijn.

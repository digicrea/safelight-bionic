# SafeLight Bionic – Bridge Protocol v0.1

**Datum:** 20 december 2026
**Status:** Concept – eerste end-to-end communicatietest

## 1. Doel

Een gestandaardiseerde communicatieverbinding tussen Bionic en de
SafeLight Extension realiseren via de Python Bridge.

Ondersteunde opdrachten in versie 0.1.0:
- `safelight.ping`
- `safelight.preview_auto_tone`
- `safelight.apply_auto_tone`

De Bridge geeft uitsluitend opdrachten door aan de SafeLight Extension.
Fotobestanden worden niet via de Bridge verstuurd.

## 2. Architectuur

Bionic MCP Client
    ↕ MCP stdio
Python MCP Server
    ↕ HTTP localhost
Python Bionic Bridge
    ↕ HTTP localhost
SafeLight Extension
    ↕
SafeLight API

## 3. Protocolidentificatie

Protocolversie: 0.1

Iedere opdracht bevat:
- protocol_version
- request_id (UUID)
- command
- payload
- timeout_ms

## 4. Opdrachtstructuur

Voorbeeld:

{
  "protocol_version": "0.1",
  "request_id": "UUID",
  "command": "safelight.ping",
  "payload": {},
  "timeout_ms": 10000
}

## 5. HTTP-endpoints

### POST /v1/commands

De MCP-server stuurt een opdracht naar de Bridge.

De Bridge valideert en plaatst de opdracht in de wachtrij.

Succes: HTTP 202 Accepted.

### GET /v1/commands/next

De SafeLight Extension vraagt of er een opdracht beschikbaar is.

- HTTP 200: opdracht beschikbaar.
- HTTP 204: geen opdracht beschikbaar.

Een opgehaalde opdracht wordt als afgeleverd geregistreerd.

### POST /v1/commands/{request_id}/result

De SafeLight Extension bezorgt het resultaat aan de Bridge.

Voorbeeld:

{
  "protocol_version": "0.1",
  "request_id": "UUID",
  "ok": true,
  "result": {
    "component": "safelight-extension",
    "status": "online"
  },
  "error": null
}

### GET /v1/commands/{request_id}/result

De MCP-server controleert of het resultaat beschikbaar is.

- HTTP 200: resultaat beschikbaar.
- HTTP 202: opdracht nog in behandeling.
- HTTP 404: onbekende opdracht.
- HTTP 410: opdracht verlopen.

## 6. Foutstructuur

Bij een fout:

{
  "protocol_version": "0.1",
  "request_id": "UUID",
  "ok": false,
  "result": null,
  "error": {
    "code": "COMMAND_FAILED",
    "message": "Description of the error",
    "retryable": false
  }
}

## 7. Toegestane opdrachten

### `safelight.ping`
Payload: `{}`
Doel: verbinding met de SafeLight Extension controleren.
Verwacht resultaat: `{"component":"safelight-extension","status":"online"}`

### `safelight.preview_auto_tone`
Payload: `{}`
Doel: SafeLight Auto Tone berekenen voor de geselecteerde foto's.
De extensie maakt een tijdelijk previewplan; er worden geen bewerkingen toegepast.
Een plan is vijf minuten geldig en bevat een UUID.

Beperkingen:
- Selectie moet minimaal één en maximaal tien foto's bevatten.
- De selectie en bewerkingsstatus mogen tijdens de berekening niet wijzigen.
- De preview bevat de voorgestelde waarden voor exposure, contrast, highlights,
  shadows, whites en blacks.

### `safelight.apply_auto_tone`
Payload: `{"plan_id":"UUID"}`
Doel: een eerder gegenereerd en nog geldig previewplan toepassen.
De extensie controleert de UUID, de selectie en de bewerkingsstatus opnieuw.
De aanpassingen worden als niet-destructieve SafeLight-ontwikkelinstellingen
opgeslagen en kunnen via de SafeLight-bewerkingsgeschiedenis ongedaan worden gemaakt.


## 8. Beveiliging en beperkingen

- Bridge luistert uitsluitend op 127.0.0.1.
- SafeLight gebruikt uitsluitend de officiële network API.
- Alleen expliciet toegestane opdrachten worden uitgevoerd.
- Versie 0.1.0 ondersteunt ping en Auto Tone-preview/toepassen.
- Maximale berichtgrootte: 64 KiB.
- Maximale wachtrij: 10 opdrachten.
- Verzoeken hebben een begrensde timeout.
- De Bridge heeft geen directe toegang tot bestanden of fotobibliotheken.
- Geen wachtwoorden, sleutels of fotogegevens in logs.
- MCP-protocol via stdout; logging via stderr.

De eerste versie gebruikt een vluchtige wachtrij in het geheugen.
Opdrachten gaan verloren wanneer de Bridge wordt herstart.
Voor deze test is dat aanvaardbaar.

## 9. Foutafhandeling

De Bridge moet:
- ongeldige JSON weigeren;
- onbekende opdrachten weigeren;
- dubbele request-ID's weigeren;
- verlopen opdrachten opruimen;
- foutmeldingen gestructureerd teruggeven;
- timeouts correct afhandelen.

## 10. Implementatievolgorde

1. Protocoldocument vastleggen.
2. Bridge uitbreiden met opdrachtwachtrij.
3. HTTP-endpoints afzonderlijk testen.
4. MCP-server verbinden met de Bridge.
5. SafeLight Extension uitbreiden met opdrachtpolling.
6. Resultaten terugsturen naar de Bridge.
7. End-to-end test uitvoeren vanuit Bionic.

## 11. Huidige status

Bewezen in de ontwikkelomgeving:
- LM Studio Bionic start de MCP-server via stdio.
- De MCP-server bereikt de lokale Python HTTP Bridge.
- De SafeLight Extension pollt de Bridge en voert toegestane opdrachten uit.
- Resultaten keren via de Bridge terug naar Bionic.
- `safelight.ping` werkt end-to-end.
- `safelight.preview_auto_tone` levert een tijdelijk previewplan.
- `safelight.apply_auto_tone` past een geldig plan toe via SafeLight's
  niet-destructieve ontwikkel-API.
- MCP Python SDK 2.4.0 werkt in de huidige virtuele omgeving.

Nog niet afgerond:
- Natuurlijke-taalbewerkingsopdrachten buiten Auto Tone.
- Een gebruiksvriendelijke configuratie-interface voor Bionic.
- Een geteste installer en updater voor de Bridge.
- Een gepubliceerde, getest releasepakket voor SafeLight Extension Manager.

De huidige actieve integratie is een ontwikkelinstallatie. De installer,
systemd-gebruikersdienst en releaseworkflow zijn voorbereidend werk en
moeten afzonderlijk worden getest voordat ze als stabiele distributie
worden aangeboden.

**Milestone 2B:** end-to-end communicatie en Auto Tone-preview/toepassen
zijn bewezen. Distributie en uitbreiding van de opdrachten volgen daarna.

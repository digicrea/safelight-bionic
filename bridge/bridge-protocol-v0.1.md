# SafeLight Bionic – Bridge Protocol v0.1

**Datum:** 20 december 2026
**Status:** Concept – eerste end-to-end communicatietest

## 1. Doel

Een gestandaardiseerde communicatieverbinding tussen Bionic en de
SafeLight Extension realiseren via de Python Bridge.

Eerste testopdracht: `safelight.ping`.

Geen fotobestanden, RAW-bewerking of andere fotografieopdrachten.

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

## 7. Eerste toegestane opdracht

`safelight.ping`

Doel:
Controleren of de SafeLight Extension opdrachten kan ontvangen
en antwoorden kan terugsturen.

Payload: leeg.

Verwacht resultaat:

{
  "component": "safelight-extension",
  "status": "online"
}

## 8. Beveiliging en beperkingen

- Bridge luistert uitsluitend op 127.0.0.1.
- SafeLight gebruikt uitsluitend de officiële network API.
- Alleen expliciet toegestane opdrachten worden uitgevoerd.
- Eerste versie ondersteunt uitsluitend safelight.ping.
- Maximale berichtgrootte: 64 KiB.
- Maximale wachtrij: 10 opdrachten.
- Verzoeken hebben een begrensde timeout.
- Geen toegang tot bestanden of fotobibliotheken.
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

Bewezen:
- SafeLight bereikt de bestaande HTTP-testserver.
- Bionic start de MCP-testserver via stdio.
- Bionic ontdekt en voert bridge_ping uit.
- MCP Python SDK 2.4.0 werkt in de virtuele omgeving.

Nog te bouwen:
- HTTP-opdrachtwachtrij.
- MCP-naar-Bridge communicatie.
- Extension polling.
- Resultaatverwerking.
- Volledige end-to-end communicatie.

**Milestone 2B:** de eerste succesvolle opdracht van
Bionic via de Bridge naar SafeLight en terug.

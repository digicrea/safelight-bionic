# SafeLight Bionic — Documentation

Deze map bevat de operationele documentatie die bij de broncode hoort.

| Document | Doel |
|---|---|
| [Operations Runbook](OPERATIONS-RUNBOOK.md) | Dagelijks starten, controleren en veilig afsluiten van de geïsoleerde SafeLight-testomgeving, de Bridge en Bionic. |
| [Bridge Protocol](../bridge/bridge-protocol-v0.1.md) | Architectuur, HTTP-endpoints, toegestane opdrachten en actuele protocolstatus. |

De uitgebreide **Technical Handover / Recovery Notes** en de **GitHub Connection & Local Git Notes** worden als afzonderlijke lokale bestanden bewaard en zijn bewust geen onderdeel van deze repository. De GitHub-verbindingsnotities bevatten account- en beheerinformatie die niet in de broncode thuishoort.

**Belangrijk:** de ontwikkelinstallatie is de bewezen fallback. De Bridge-installer, updater en releaseworkflow zijn nog niet volledig in een geïsoleerde praktijktest gevalideerd. Vervang de actieve ontwikkelomgeving niet voordat die tests geslaagd zijn.

# PRD: QuotaNotch

**Status:** Abgestimmt  
**Projektname:** `QuotaNotch`  
**Plattform:** macOS 14 oder neuer  
**Grundlage:** Fork einer stabilen Version von [TheBoredTeam/boring.notch](https://github.com/TheBoredTeam/boring.notch)

## 1. Zusammenfassung

QuotaNotch ist eine kleine native macOS-Notch-App, die Mediensteuerung mit den Nutzungslimits von Codex und Claude verbindet.

Die App basiert auf Boring Notch, erhält jedoch ein eigenes Branding und einen deutlich reduzierten Funktionsumfang. Nicht benötigte Upstream-Funktionen und Abhängigkeiten werden entfernt. QuotaNotch enthält keine Systemstatistiken, keine Telemetrie und keine eigene Provider-Authentifizierung.

## 2. Problem

Boring Notch bietet eine gute Mediensteuerung, zeigt jedoch keine Codex- oder Claude-Limits. CodexBar stellt diese Daten zuverlässig bereit, zeigt sie aber primär in der Menüleiste. Nutzer sollen Medien und ihre wichtigsten AI-Nutzungslimits in einer gemeinsamen Notch-Oberfläche sehen können, ohne ein zusätzliches dauerhaft sichtbares Menüleistensymbol zu benötigen.

## 3. Ziele

1. Aktive Medien aus der Notch steuern.
2. Session- und Wochenlimits von Codex und Claude kompakt darstellen.
3. Reset-Zeitpunkte verständlich anzeigen.
4. Medien und AI-Limits in einer gemeinsamen nativen SwiftUI-Oberfläche verbinden.
5. CodexBar als optionale externe und vertrauenswürdige Datenquelle verwenden.
6. Keine Zugangsdaten, Account-Identitäten oder rohen Provider-Ausgaben speichern.
7. Geringen Ressourcenverbrauch und wenige Hintergrundabfragen sicherstellen.
8. Boring Notch auf einen klaren, wartbaren Funktionsumfang reduzieren.

## 4. Nicht-Ziele

- Keine CPU-, RAM-, Akku- oder sonstigen Systemstatistiken.
- Kein allgemeines Widget- oder Plugin-System.
- Kein eingebauter Coding-Agent.
- Kein Ausführen von AI-generiertem Code.
- Kein Ersatz für die vollständige CodexBar-Oberfläche.
- Keine eigene Codex-, Claude- oder Spotify-Anmeldung.
- Keine Spotify-Web-API-Integration.
- Keine Unterstützung weiterer AI-Anbieter in Version 1.
- Keine automatische Installation oder Aktualisierung der CodexBar-CLI.
- Keine Mac-App-Store-Veröffentlichung in Version 1.
- Keine automatische App-Aktualisierung in Version 1.
- Keine Telemetrie und kein externer Crash-Reporting-Dienst.

## 5. Zielgruppe

Mac-Nutzer, die Medien sowie Codex und/oder Claude verwenden und deren wichtigste Nutzungslimits ohne zusätzliche dauerhaft sichtbare Menüleistensymbole prüfen möchten. Unterstützt werden MacBooks mit physischer Notch sowie Macs und externe Displays ohne Notch.

## 6. Funktionale Anforderungen

### 6.1 Medien

Die geöffnete Notch zeigt bei verfügbaren Now-Playing-Daten:

- Cover
- Titel
- Künstler
- Zurück
- Pause beziehungsweise Fortsetzen
- Weiter

Nicht enthalten sind eine verschiebbare Zeitleiste, Lautstärke, Shuffle, Repeat, Favoriten und frei konfigurierbare Medien-Slots.

Wenn kein Medium aktiv ist, verschwindet der Medienbereich vollständig. Die AI-Limits bleiben verfügbar und rücken nach oben.

#### Medienquellen

- Auf macOS 15.4 oder neuer wird generisches macOS Now Playing bevorzugt.
- Die bestehende Boring-Notch-Integration über MediaRemoteAdapter darf weiterverwendet werden.
- Diese Integration verwendet ein privates macOS-Framework und muss entsprechend dokumentiert werden.
- Auf macOS 14 sowie bei technischem Ausfall der generischen Integration wird Spotify direkt über AppleScript unterstützt.
- Die Spotify-Automationsberechtigung wird nur angefragt, wenn Spotify läuft und der Fallback tatsächlich benötigt wird.
- Vor der Berechtigungsanfrage erscheint eine verständliche Erklärung.
- Eine Ablehnung beeinträchtigt die AI-Funktionen nicht.
- Version 1 bietet keine manuelle Auswahl der Medienquelle.

### 6.2 Codex-Limits

Wenn Codex aktiviert ist, zeigt die Codex-Karte:

- Session-Verbrauch in Prozent
- Wochenverbrauch in Prozent
- Fortschrittsbalken für verfügbare Zeitfenster
- Countdown bis zum jeweiligen Reset
- Aktualitäts- oder Fehlerzustand

Die Anzeige verwendet immer den verbrauchten Anteil, zum Beispiel `Session 72% used`. Ein voller Balken steht damit für hohen Verbrauch.

### 6.3 Claude-Limits

Wenn Claude aktiviert ist, zeigt die Claude-Karte:

- Session-Verbrauch in Prozent
- Wochenverbrauch in Prozent
- Fortschrittsbalken für verfügbare Zeitfenster
- Countdown bis zum jeweiligen Reset
- Aktualitäts- oder Fehlerzustand

### 6.4 Fehlende Zeitfenster

Nur tatsächlich gelieferte Zeitfenster erhalten einen Fortschrittsbalken. Fehlt ein normalerweise erwartetes Wochenfenster, darf ein dezenter Hinweis wie `Weekly limit not reported` erscheinen. Die App erfindet keine Werte oder Reset-Zeitpunkte.

### 6.5 Nicht enthaltene Provider-Daten

Version 1 zeigt nicht:

- Credits
- Pace-Prognosen
- Planinformationen
- E-Mail-Adressen
- Organisationen
- Login-Methoden
- Account-Umschaltung
- mehrere Accounts gleichzeitig

QuotaNotch verwendet ausschließlich den von CodexBar standardmäßig aufgelösten Account eines Providers.

### 6.6 Provider-Aktivierung

- Codex und Claude sind beim ersten Start beide deaktiviert.
- Beide Provider können unabhängig voneinander in den Einstellungen aktiviert werden.
- Beim ersten Öffnen erscheint einmalig der kompakte Hinweis `Enable AI usage providers in Settings`.
- Der Hinweis verschwindet dauerhaft, sobald ein Provider aktiviert oder der Hinweis geschlossen wurde.
- Das Aktivieren prüft CLI und Version und startet sofort eine Abfrage.
- Das Deaktivieren bricht eine laufende Abfrage für diesen Provider ab und entfernt dessen Karte sofort.
- Sind beide Provider bewusst deaktiviert, wird kein AI-Statusindikator angezeigt und es erfolgen keine Provider-Abfragen.

### 6.7 Aktualisierung

- Bei geöffneter Notch werden aktivierte Provider höchstens alle fünf Minuten aktualisiert.
- Bei geschlossener Notch werden aktivierte Provider höchstens alle 15 Minuten aktualisiert.
- Beim Öffnen wird sofort aktualisiert, wenn die Daten älter als fünf Minuten sind.
- Ein manueller Refresh ist über einen kleinen Button in der AI-Sektion möglich.
- Manuelle Aktualisierung darf das normale Intervall umgehen.
- Parallele Doppelabfragen desselben Providers sind nicht erlaubt.
- Codex und Claude werden unabhängig und parallel abgefragt.
- Jede Provider-Abfrage hat ein Timeout von 30 Sekunden.
- Ein fehlgeschlagener Provider darf den anderen Provider und die Mediensteuerung nicht beeinträchtigen.

### 6.8 Cache und veraltete Daten

- Der letzte erfolgreiche Provider-Zustand wird als kleiner bereinigter Cache persistiert.
- Der Cache enthält nur Provider-ID, Prozentwerte, Zeitfenster, Reset-Zeitpunkte, Quelle, CLI-Version und Aktualisierungszeitpunkt.
- Der Cache überlebt einen App-Neustart.
- Nach dem Start werden Cache-Daten sofort sichtbar, als veraltet markiert und im Hintergrund aktualisiert.
- Der letzte erfolgreiche Wert bleibt bei Fehlern sichtbar.
- Daten, die älter als 15 Minuten sind, werden deutlich als veraltet markiert.
- Abgelaufene Reset-Zeitpunkte werden nicht als weiterhin gültig dargestellt.

## 7. Benutzeroberfläche

Die sichtbare Produktsprache ist in Version 1 Englisch. Neue Texte müssen nicht in weitere Sprachen übersetzt werden.

### 7.1 Eingeklappte Notch

- Die bestehende kompakte Medien-Live-Activity bleibt erhalten.
- Es werden keine permanenten AI-Prozentwerte angezeigt.
- Kein AI-Indikator erscheint, wenn alle aktuellen Werte unter 90 Prozent liegen.
- Ein roter Punkt erscheint, wenn ein verfügbares Zeitfenster eines aktivierten Providers mindestens 90 Prozent verbraucht hat.
- Ein gelber Punkt erscheint bei veralteten Daten oder Providerfehlern.
- Sind beide Provider deaktiviert, erscheint kein AI-Indikator.
- Der Indikator verwendet keine Animation.

### 7.2 Ausgeklappte Notch

Medien und AI-Limits erscheinen in einer gemeinsamen Ansicht ohne Tabs:

1. Optionaler Medienbereich
2. AI-Limit-Karten
3. Kleiner manueller Refresh innerhalb der AI-Sektion

Sind beide Provider aktiv, werden die Karten bei ausreichender Breite nebeneinander und andernfalls untereinander angeordnet. Eine einzelne Karte nutzt die verfügbare Breite, wird aber nicht unnötig gestreckt.

### 7.3 Farben

- Codex verwendet ein kühles Grün.
- Claude verwendet ein warmes Terrakotta.
- Providerfarben werden auf Icon, Fortschrittsfüllung und kleine Akzente begrenzt.
- Ab 90 Prozent ersetzt Rot die Providerfarbe des betroffenen Werts.
- Bei veralteten oder fehlerhaften Daten wird Gelb verwendet.
- Die restliche Oberfläche bleibt visuell nah an Boring Notch.

### 7.4 Reset-Zeiten

- Primär wird ein lokalisierter Countdown angezeigt, zum Beispiel `in 2 hr 14 min`.
- Die absolute lokale Uhrzeit ist als Tooltip verfügbar.
- Nach Ablauf eines Reset-Zeitpunkts gilt dieser als unbekannt, bis neue Daten vorliegen.

### 7.5 Fehlerzustände

Direkt in der Karte werden nur kurze, bereinigte Kategorien angezeigt:

- `Authentication required`
- `CLI unavailable`
- `Offline`
- `Timed out`
- `Unsupported response`
- `CodexBar update required`

Rohe Fehlermeldungen und technische Details erscheinen nicht in der Notch.

### 7.6 Einstellungen

Version 1 enthält ausschließlich:

- Start at login
- Menüleistensymbol ein- oder ausblenden
- Bevorzugtes Display
- Automatischer Displaywechsel
- Anzeige auf allen Displays
- Öffnen per Hover
- Hover-Verzögerung
- Notch-Größe auf Displays mit physischer Notch
- Notch-Größe auf Displays ohne physische Notch
- Codex aktivieren oder deaktivieren
- Claude aktivieren oder deaktivieren
- automatisch erkannter CodexBar-Pfad
- manuell gewählter CodexBar-Pfad
- Diagnostics
- About
- Quit

Das Menüleistensymbol ist standardmäßig deaktiviert. Einstellungen, About und Quit sind über ein kleines Menü in der geöffneten Notch erreichbar.

Nicht übernommen werden Themes, Kalender, Shelf, HUD-Ersetzung, Batterieanzeige, Webcam, Gestensteuerung, Medien-Slots und sonstige Appearance-Optionen.

### 7.7 Öffnungsinteraktion

- Öffnen per Hover und Klick bleibt erhalten.
- Die Hover-Verzögerung bleibt konfigurierbar.
- Komplexe Gestensteuerung wird entfernt.

### 7.8 Barrierefreiheit

- Alle Aktionen müssen per Tastatur erreichbar sein.
- VoiceOver muss Provider, Zeitfenster, Verbrauch, Reset und Zustand verständlich vorlesen.
- Fortschrittsbalken erhalten semantische Accessibility-Werte.
- Animationen respektieren die macOS-Einstellung `Reduce Motion`.

## 8. Display-Unterstützung

QuotaNotch unterstützt:

- MacBooks mit physischer Notch
- interne Displays ohne Notch
- externe Displays
- ein fest ausgewähltes Display
- automatischen Wechsel auf das aktive Display
- gleichzeitige Anzeige auf allen Displays

Standardmäßig wird nur das ausgewählte Hauptdisplay verwendet. Die vorhandene Display-Infrastruktur von Boring Notch soll möglichst unverändert erhalten bleiben.

Provider-Daten und Cache werden displayübergreifend geteilt. Es werden keine separaten CLI-Abfragen pro Display gestartet.

## 9. Technischer Ansatz

### 9.1 Fork und Upstream

- Ausgangspunkt ist die neueste stabile Boring-Notch-Version zum Beginn der Implementierung.
- Der vollständige Fork bleibt unter GPLv3.
- Die Git-Historie des Forks bleibt erhalten.
- QuotaNotch-spezifische Daten- und UI-Module werden klar von verbleibender Upstream-Logik getrennt.
- Upstream-Änderungen werden später selektiv übernommen.
- Nicht benötigte Funktionen und Abhängigkeiten werden entfernt, auch wenn dies einzelne Upstream-Merges aufwendiger macht.

### 9.2 Zu entfernende Upstream-Bereiche

Soweit danach ungenutzt, werden insbesondere entfernt:

- Kalender
- Shelf und Sharing-Funktionen
- Webcam und Mirror
- HUD-Ersetzung
- Batterie-Live-Activities
- Gestensteuerung
- frei konfigurierbare Medien-Slots
- Lyrics
- automatische Updates über Sparkle
- zugehörige Packages, Helper, Berechtigungen und Einstellungen

Der Upstream-Sparkle-Appcast darf nicht weiterverwendet werden.

### 9.3 CodexBar-Integration

CodexBar ist eine optionale externe Installation. QuotaNotch startet und funktioniert für Medien auch ohne CodexBar.

Vorgesehene Aufrufe:

```text
codexbar usage --provider codex --format json
codexbar usage --provider claude --format json
```

Anforderungen:

- `Process` ohne Shell verwenden.
- Ausschließlich feste Argumentlisten verwenden.
- Provider getrennt und parallel abfragen.
- Standardausgabe als nicht vertrauenswürdige Eingabe behandeln.
- JSON strikt validieren.
- Unbekannte zusätzliche JSON-Felder tolerieren.
- Prozess und untergeordnete Verarbeitung nach 30 Sekunden abbrechen.
- Standardfehler nicht persistieren oder ungefiltert protokollieren.
- CodexBars automatische Datenquellenstrategie respektieren.
- Keine eigenen Netzwerkzugriffe für Provider-Limits durchführen.
- Keine CodexBar-Anmeldedaten lesen, kopieren oder verändern.

Die korrekte Mindestversion und das konkrete JSON-Schema werden vor der Implementierung gegen eine veröffentlichte CodexBar-Version geprüft und dokumentiert.

### 9.4 CLI-Erkennung

Die Erkennung erfolgt in dieser Reihenfolge:

1. explizit vom Nutzer gewählter Pfad
2. bekannte Installationspfade wie `/usr/local/bin/codexbar` und `/opt/homebrew/bin/codexbar`
3. sicher aufgelöster `PATH`

Vor Verwendung werden geprüft:

- Datei existiert
- Datei ist ausführbar
- Version kann ohne Shell abgefragt werden
- Version erfüllt die dokumentierte Mindestversion

Ein manueller Pfad wird über einen Dateiauswahldialog gewählt und nicht als frei zusammengesetzter Shell-String übernommen.

### 9.5 Fehlende CLI und Anmeldung

Bei fehlender CLI erscheint ein gemeinsamer kompakter Einrichtungszustand mit:

- kurzer Erklärung
- geprüften Standardsuchpfaden
- Link zur offiziellen CodexBar-CLI-Dokumentation

QuotaNotch installiert oder aktualisiert CodexBar nicht selbst.

Bei fehlender Provider-Anmeldung zeigt die betroffene Karte `Authentication required` und verweist auf die offizielle CodexBar-Anleitung. QuotaNotch startet keine Anmeldeprozesse.

### 9.6 Sandbox

Version 1 ist bewusst nicht sandboxed. Gründe sind:

- Ausführung einer externen CLI
- optionaler benutzerdefinierter CLI-Pfad
- Spotify-Steuerung über AppleScript
- generisches Now Playing über ein privates Framework

Die fehlende Sandbox wird durch eine kleine Angriffsfläche, feste Prozessargumente, Pfad- und Versionsvalidierung, Timeouts, minimale Persistenz und fehlende eigene Provider-Netzwerkzugriffe kompensiert.

## 10. Sicherheit und Datenschutz

- Keine Telemetrie.
- Kein externer Crash-Reporter.
- Keine eigene Provider-Authentifizierung.
- Keine Zugangsdaten speichern.
- Keine E-Mail-Adressen, Organisationen oder Login-Methoden speichern.
- Keine Cookies oder Token lesen, kopieren oder protokollieren.
- Keine rohe CodexBar-Ausgabe persistieren.
- Keine Secrets in Logs, Tests oder Diagnosen.
- Keine Shell und keine frei zusammengesetzten Kommandos.
- Keine automatisch heruntergeladenen oder dynamisch ausgeführten Erweiterungen.
- Keine eigenen Provider-Netzwerkzugriffe.
- CodexBar-Ausgabe stets als nicht vertrauenswürdige Eingabe behandeln.
- Cache auf die notwendigen bereinigten Nutzungsfelder begrenzen.

## 11. Diagnosebericht

Ein bewusst vom Nutzer ausgelöster, kopierbarer Diagnosebericht darf enthalten:

- QuotaNotch-Version
- macOS-Version
- CPU-Architektur
- erkannter CodexBar-Pfad
- CodexBar-Version
- letzte grobe Fehlerkategorie pro aktiviertem Provider
- Zeitstempel der letzten erfolgreichen und fehlgeschlagenen Abfrage

Er darf nicht enthalten:

- rohe Standardausgabe oder Standardfehlerausgabe
- E-Mail-Adressen
- Organisationen
- Cookies oder Token
- Account-Bezeichnungen
- vollständige Pfade innerhalb des Benutzerverzeichnisses
- Umgebungsvariablen mit potenziellen Secrets

## 12. Abhängigkeiten

- macOS 14 oder neuer
- Boring Notch als GPLv3-Upstream
- CodexBar-CLI für AI-Limits, separat unter MIT lizenziert
- MediaRemoteAdapter für generisches Now Playing auf unterstützten macOS-Versionen
- Spotify und macOS-Automationsberechtigung nur für den Spotify-Fallback

Alle verbleibenden Abhängigkeiten und eingebetteten Binärdateien müssen mit Version, Zweck und Lizenz dokumentiert werden.

## 13. Lizenzierung und Branding

- QuotaNotch verwendet einen eigenen Namen, ein eigenes Icon und eine eigene Bundle-ID.
- Das Projekt wird als GPLv3-Fork veröffentlicht.
- Boring Notch wird klar als Grundlage attribuiert.
- Änderungen gegenüber dem Upstream werden als solche gekennzeichnet.
- Der vollständige korrespondierende Quellcode bleibt verfügbar.
- CodexBar-Code wird nicht kopiert oder eingebettet.
- Die separat installierte CodexBar-CLI wird lediglich als externer Prozess aufgerufen.
- MediaRemoteAdapter und alle verbleibenden Abhängigkeiten werden in den Lizenzhinweisen berücksichtigt.

Das QuotaNotch-Icon soll eine abstrahierte Notch mit zwei kompakten Nutzungslinien kombinieren und die grünen beziehungsweise terrakottafarbenen Provider-Akzente aufnehmen, ohne Boring-Notch-Markenelemente zu kopieren.

## 14. Qualitätsanforderungen

- Keine UI-Blockierung während externer Prozesse.
- Keine parallelen Doppelabfragen desselben Providers.
- Vollständige Isolation von Codex- und Claude-Fehlern.
- Stabilität bei fehlender CLI, alter CLI, fehlender Anmeldung, ungültigem JSON, Timeout und Offline-Zustand.
- Parser-Unit-Tests mit bereinigten JSON-Fixtures.
- Tests für fehlende und zusätzliche JSON-Felder.
- Tests für Cache-Migration und beschädigte Cache-Daten.
- Tests für Reset-Zeitpunkte und lokalisierte Countdowns.
- Tests für Prozess-Timeout und Abbruch.
- Keine Secrets oder Identitätsdaten in Fixtures.
- Ressourcenverbrauch im geschlossenen und geöffneten Zustand dokumentieren.
- VoiceOver, Tastaturnavigation und Reduce Motion prüfen.
- macOS 14 mit Spotify-Fallback sowie macOS 15.4+ mit generischem Now Playing testen.
- Displaywechsel und gleichzeitige Anzeige auf mehreren Displays testen.

## 15. Erfolgskriterien für Version 1

- Medien lassen sich über Zurück, Pause/Fortsetzen und Weiter steuern.
- Spotify funktioniert auf macOS 14 über den dokumentierten Fallback.
- Generisches Now Playing funktioniert auf unterstützten neueren macOS-Versionen.
- Codex und Claude können unabhängig aktiviert und deaktiviert werden.
- Session- und Wochenlimits erscheinen gemeinsam in der geöffneten Notch.
- Reset-Countdowns und absolute Tooltips sind korrekt.
- Kritische, veraltete und fehlerhafte Zustände sind eindeutig unterscheidbar.
- Die App funktioniert auf internen und externen Displays.
- Die App bleibt ohne CodexBar vollständig für Medien nutzbar.
- Fehlende CLI, fehlende Anmeldung, alte Version, ungültige Ausgabe, Timeout und Netzwerkfehler führen nicht zum Absturz.
- Kein Zugangstoken und keine Account-Identität werden gespeichert oder protokolliert.
- Kein deaktivierter Provider verursacht Hintergrundabfragen.
- Kein dauerhaftes Menüleistensymbol ist erforderlich.

## 16. Geplante Phasen

### Phase 1: Technische Validierung

- stabile Boring-Notch-Ausgangsversion festlegen
- Fork mit vollständiger Historie anlegen
- Lizenzen und eingebettete Binärdateien prüfen
- CodexBar-Mindestversion und JSON-Schema versioniert dokumentieren
- generisches Now Playing und Spotify-Fallback auf Zielsystemen validieren

### Phase 2: Reduktion des Upstreams

- eigenes Branding und Bundle-ID einführen
- nicht benötigte Features, Einstellungen, Helper und Abhängigkeiten entfernen
- automatische Updates entfernen
- verbleibende Medien- und Displayfunktionen absichern

### Phase 3: Datenebene

- sicherer Prozessadapter
- CLI-Erkennung und Versionsprüfung
- Codex- und Claude-Parser
- Fehlerklassifikation
- bereinigter persistenter Cache
- Refresh-Koordination, Timeout und Abbruch

### Phase 4: UI

- responsive Provider-Karten
- Einrichtungs-, Lade-, Fehler- und veraltete Zustände
- kritischer Indikator in der geschlossenen Notch
- manueller Refresh
- reduziertes Einstellungsfenster und Notch-Menü

### Phase 5: Qualität und Veröffentlichung

- Unit-, Integrations- und UI-Tests
- Accessibility-Prüfung
- Ressourcenmessung
- Tests auf macOS 14 und macOS 15.4+
- Tests mit physischen und virtuellen Notches auf mehreren Displays
- Diagnosebericht
- Build-Anleitung, Attributionen und Lizenztexte
- öffentliche Quellcode-Veröffentlichung ohne automatischen Updater

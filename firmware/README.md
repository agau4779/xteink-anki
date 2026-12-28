# Firmware für Xteink X4 und X4 Classic (CrossPoint 2.1.0)

Die Geräteseite ist als nachvollziehbarer Patch gegen die unveränderte
CrossPoint-Version 2.1.0 abgelegt. Damit wird das große Upstream-Repository
nicht in dieses Projekt kopiert.

Basis:

- CrossPoint-Tag: `2.1.0`
- CrossPoint-Commit: `67cd59b8ee37008f0d766fd36ee4be4cebf0fb50`
- Patch: `patches/crosspoint-2.1.0-anki.patch`

| Gerät | Chip | PlatformIO-Umgebung | Datei in `dist/` |
| --- | --- | --- | --- |
| Xteink X4 | ESP32-C3 | `gh_release` | `crosspoint-2.1.0-xteink-anki-x4.bin` |
| Xteink X4 Classic | ESP32-S3 | `x4c-gh_release` | `crosspoint-2.1.0-xteink-anki-x4c.bin` |

Der alte Patch gegen CrossPoint 1.4.1 (nur X4) bleibt unter
`patches/crosspoint-1.4.1-anki.patch` erhalten, wird aber nicht weiterentwickelt.

Der Patch ergänzt:

- einen eigenen **Anki**-Eintrag im CrossPoint-Hauptmenü,
- Download aller fälligen Stapel als speicherschonendes NDJSON,
- Auswahl und Wechsel zwischen geladenen Stapeln am Gerät,
- persistente Karten, pro-Stapel-Warteschlangen und Bewertungen auf der SD-Karte,
- Offline-Anzeige von Frage und Antwort mit mehrseitigem Text,
- **Kartenschrift:** Standard UI-Schrift mit Deutsch + modernem/polytonischem
  Griechisch; optional Reader-/SD-Schrift für weitere Sprachen,
- **Max. Karten pro Stapel** und **gesamt** in Geräte- und Web-Einstellungen
  (werden beim Pull an das Add-on gesendet),
- Schriftgröße (Klein/Mittel/Groß), Ausrichtung (Hochkant/Quer), Händigkeit,
- Blättern über die Seitentasten (Page Up/Down),
- **Flag:** X4-Seitentasten teilen sich **einen** ADC → Hoch+Runter gleichzeitig
  geht dort hardwareseitig **nicht**. Auf X4 und X4 Classic gilt daher:
  - **Bestätigen + Hoch/Runter** (Chord über zwei ADCs), oder
  - **Hoch oder Runter ~0,55 s halten** (Kurzdruck blättert beim Loslassen)
  → Rotflag 0↔1; Icon rechts der Progress-Bar; Sync Pull/Push,
- **Progress:** zählt nur abgeschlossene Karten (Gut/Einfach bzw. Hard ohne
  Requeue); **Nochmal** und **Schwer** auf Lernkarten füllen den Balken nicht,
- **Version:** Anki-Menü + Anki-Einstellungen zeigen Firmware-Version im Header
  (Release: `2.1.0-anki-2.6.1`; auch Boot/System-Einstellungen),
- Platzhalter bei leeren Kartenseiten; Mac-Add-on mit Feld-Fallback,
- Bewertungen `Nochmal`, `Schwer`, `Gut` und `Einfach`,
- erneute lokale Einplanung von Lernkarten nach `Nochmal`/`Schwer`,
- fehlertoleranten Upload mit Batch-ID (JSON: Reviews + Flags) sowie
- Eingabe von Mac-Serveradresse und API-Token am Gerät oder im CrossPoint-Webzugang.

## Bauen

Benötigt werden Git, Python 3.10 oder neuer sowie pioarduino/PlatformIO
(`pio` im PATH oder `~/.platformio/penv/bin/pio`).

**Agent/Release-Regel:** Nach jeder Firmware-Änderung (Patch, UI, Sync-Protokoll)
wird `./firmware/build.sh` ausgeführt und beide Binärdateien in `dist/`
(+ `dist/SHA256SUMS`) aktualisiert — nicht nur der Patch.

```bash
./firmware/build.sh        # X4 und X4 Classic
./firmware/build.sh x4     # nur X4
./firmware/build.sh x4c    # nur X4 Classic

CROSSPOINT_VERSION=1.4.1 ./firmware/build.sh   # alter Stand, nur X4
```

Das Skript klont ausschließlich die festgelegte CrossPoint-Version in
`.firmware-build/`, prüft den exakten Commit, wendet den Patch an, baut und
kontrolliert Schriftzeichen, Größe (App-Partition: 6 553 600 Byte) und die
Gerätekennung im Image. Ergebnis:

```text
dist/crosspoint-2.1.0-xteink-anki-x4.bin
dist/crosspoint-2.1.0-xteink-anki-x4c.bin
```

Bricht der X4-Build mit `No module named 'SCons.Tool.FortranCommon'` ab, hat
PlatformIO in seiner internen Umgebung eine zu neue Core-Version installiert.
Abhilfe (wie in der CI von CrossPoint), danach das Skript erneut starten:

```bash
uv pip install --python ~/.platformio/penv/bin/python "pioarduino==6.1.19"
```

Der Checkout-Pfad enthält einen kurzen Hash des Patches. Dadurch bleiben
aufeinanderfolgende Firmware-Stände getrennt und ein älterer Build-Ordner kann
keine Konflikte beim Anwenden eines neueren Patches verursachen.

## Flashen

Die Dateien sind **nicht austauschbar**: X4 und X4 Classic haben verschiedene
Prozessoren. Beide setzen das Partitionslayout von CrossPoint voraus. CrossPoint
2.1.0 lehnt eine Datei für das falsche Gerät beim Update ab; der Web-Flasher und
`esptool` prüfen das unter Umständen nicht.

Am einfachsten wird sie im offiziellen CrossPoint-Web-Flasher als
**Custom .bin** gewählt. Alternativ kann CrossPoint die Datei von der
SD-Karte über **Einstellungen → Firmware von SD** installieren. Während des
Updates müssen Stromversorgung und SD-Karte verbunden bleiben.

**Geräte mit USB-Sperre** (teils von Drittanbietern): Das Unlocker-Werkzeug von
CrossPoint unterstützt offiziell nur CrossPoint und CrossInk. Andere Firmware
kann ein solches Gerät laut CrossPoint dauerhaft unbrauchbar machen. Bitte zuerst
die [Warnung](https://github.com/crosspoint-reader/crosspoint-reader#usb-locked-devices-xteink-unlocker) lesen.

Ein späteres Online-Update installiert die offizielle CrossPoint-Firmware
**ohne** Anki. Danach muss die Anki-Datei erneut geflasht werden.

## Gerät über den Webzugang einrichten

1. Am Gerät **Datentransfer → Netzwerk beitreten** öffnen.
2. Am Mac die auf dem Gerät angezeigte Adresse oder
   `http://crosspoint.local/settings` öffnen.
3. Unter **Anki Offline Sync** eintragen:
   - **Mac-Server-URL**, z. B. `http://192.168.1.23:5050`
   - **API-Token** aus **Werkzeuge → Xteink Status** in Anki
   - **Max. Karten pro Stapel** und **Max. Karten gesamt** (1–1000; werden
     beim Pull mitgeschickt)
   - **Kartenschrift / Use reader / SD font:** aus = UI-Schrift mit
     Deutsch/Griechisch; an = Reader- oder SD-Schrift
4. **Save Anki settings** wählen.

**Kartenschrift (Sprachen):**

- **Standard (empfohlen für Griechisch):** UI-Schrift mit Deutsch sowie
  modernem und polytonischem Griechisch. Am Gerät:
  **Anki → Anki-Einstellungen → Kartenschrift → UI (DE/Griechisch)**.
- **Automatisch:** Fehlen der UI-Schrift Zeichen (z. B. Chinesisch), nutzt die
  Kartenseite die gewählte Reader-Schrift, sofern diese sie enthält. Für
  traditionelles Chinesisch eignet sich **NotoSansTC**.
- **Andere Schriften/Sprachen immer verwenden:** Unter **Fonts** eine Schriftfamilie
  hochladen, in **Einstellungen → Schrift** wählen, dann in Anki
  **Kartenschrift → Reader / SD-Schrift** bzw. im Web den Schalter
  **Use reader / SD font** einschalten.

Das Token ist im Webzugang nur beschreibbar: Ein gespeichertes Token wird
nicht an den Browser zurückgesendet. Ein leeres Tokenfeld behält den bisherigen
Wert. Die Daten bleiben auf der SD-Karte über Neustarts hinweg gespeichert.

Die Serveradresse bleibt ebenfalls gespeichert, die IP-Adresse des Macs kann
sich durch DHCP jedoch ändern. Für eine dauerhaft gleiche Adresse empfiehlt
sich eine DHCP-Reservierung für den Mac im Router.

## Alternative Eingabe am Gerät

In **Anki → Anki-Einstellungen** werden eingetragen:

- `Mac-Serveradresse`: zum Beispiel `http://192.168.1.23:5050`
- `API-Token`: aus **Werkzeuge → Xteink Status** in Anki
- `Max. Karten / Stapel` und `Max. Karten gesamt` (per Bestätigen durchschalten)
- `Kartenschrift`: UI (DE/Griechisch) oder Reader / SD-Schrift

Danach:

1. **Heutige Karten laden** – lädt alle fälligen Top-Level-Stapel
2. Bei mehreren Stapeln den gewünschten **Stapel wählen**; während des
   Lernens mit Zurück ins Menü und einen anderen Stapel wählen
3. **Karten lernen** (bei nur einem Stapel) – ohne WLAN
4. **Bewertungen übertragen**, sobald alle Stapel fertig sind und Anki auf
   dem Mac geöffnet ist

Die lokalen Dateien liegen unter `/.crosspoint/anki-*`. Offene Bewertungen
werden erst gelöscht, wenn der Mac den Batch eindeutig bestätigt hat.

# Blitztext (Fork)

Blitztext ist eine experimentelle macOS-Menüleisten-App, die gesprochene Sprache in
Text umwandelt: Hotkey drücken, sprechen, Text zurückbekommen, optional umschreiben
lassen und dort einfügen, wo der Cursor steht.

> **Hinweis zur Herkunft:** Dies ist ein **Fork**. Die App selbst – Konzept,
> Architektur und der allergrößte Teil des Codes – stammt **nicht von mir**, sondern
> aus dem Original-Projekt **[blitztext-app von cmagnussen](https://github.com/cmagnussen/blitztext-app)**
> (MIT-Lizenz). Ich habe das Projekt als Lern- und Bastelvorlage genommen und einige
> eigene Anpassungen vorgenommen. Was genau ich geändert habe, steht weiter unten und
> ausführlich in [CHANGES.md](CHANGES.md).

---

## Was vom Original stammt

Das gesamte Grundgerüst der App:

- Die vier Workflows: **Blitztext** (Transkription), **Blitztext+** (Transkription +
  Umschreiben), **Blitztext $%&!** (Frust → ruhige Nachricht), **Blitztext :)**
  (Emojis ergänzen).
- Online-Transkription via OpenAI Whisper, Umschreiben via OpenAI Chat, optionale
  lokale Transkription via WhisperKit/CoreML.
- Menüleisten-UI, Hotkey-Handling, Auto-Paste, Keychain-Speicherung des API-Keys,
  Einstellungen, Onboarding und das Build-Skript.

Mit anderen Worten: Die eigentliche Leistung steckt im Original. Mein Anteil ist
Feinschliff und ein paar Zusatzfunktionen obendrauf.

## Was ich in diesem Fork ergänzt/geändert habe

Vollständig und mit Begründung in [CHANGES.md](CHANGES.md). Kurzfassung:

1. **Zwischenablage-Verlauf** – eine „Verlauf"-Sektion zeigt die letzten Ergebnisse;
   ein Klick kopiert sie erneut in die Zwischenablage (nur im Arbeitsspeicher).
2. **Frosted-Glass-Hintergrund** mit dezentem, zustandsreaktivem Akzent-Glow.
3. **Neues Icon** für App und Menüleiste: ein Blitz in der Schallwelle, der beim
   Aufnehmen gelb pulsiert.
4. **Aufgeräumte Kopfzeile** (Logo, Wortmarke, „Bereit", „macOS Preview" entfernt).
5. **Selbstanpassende Popover-Größe** – das Menü umschließt seinen Inhalt.
6. **Build-Fix** für das Bauen aus einem iCloud-Drive-Ordner.
7. **Alternativ-Kürzel ohne fn** – frei belegbar, für externe Tastaturen.
8. **Mikrofon je nach Deckel** – offen MacBook, zu iPhone, beides einstellbar. Klare
   Meldung, wenn keine Aufnahme möglich ist.
9. **Aufnahme-Pille** am unteren Bildschirmrand, Escape und ✕ verwerfen die Aufnahme.
10. **Menü und Einstellungen im Raycast-Look**, immer dunkel.
11. **Neue OpenAI-Modelle** (`gpt-transcribe`, `gpt-6-luna`).

---

## Bauen und Starten

**Voraussetzungen:** macOS 14+, vollständiges Xcode 16+ (nicht nur die Command Line
Tools), [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```bash
# einmalig sicherstellen, dass Xcode aktiv ist:
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
# oder dauerhaft:  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer

./build.sh --install --run
```

Das erzeugte `.app` ist nur ad-hoc signiert (lokale Entwicklung, nicht notarisiert).

**Beim ersten Start:** entweder den eigenen OpenAI-API-Key für die Online-Workflows
eintragen (wird im macOS-Keychain gespeichert) **oder** ein WhisperKit-Modell für die
rein lokale Transkription installieren. Die Umschreib-Workflows benötigen weiterhin
OpenAI.

**Berechtigungen:** Mikrofon (Aufnahme) und Bedienungshilfen (automatisches Einfügen).

---

## Lizenz

Code unter der **MIT-Lizenz** – siehe [LICENSE](LICENSE). Die ursprüngliche
Urheberschaft des Original-Projekts bleibt erhalten. Projektnamen, Logos und
App-Icons sind damit nicht automatisch als Marken freigegeben.

Dieses Repository ist ein privates, nicht-kommerzielles Lernprojekt – ohne Gewähr
und ohne Support-Zusage.

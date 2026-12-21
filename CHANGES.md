# Änderungen an Blitztext

Dieser Fork basiert auf [blitztext-app von cmagnussen](https://github.com/cmagnussen/blitztext-app).
Diese Datei dokumentiert alle Anpassungen am ursprünglichen Code.

**Aktuelle Version:** 1.9.2 (2026-12-21)

## Patchnote 1.7 bis 1.9.1

- **Aufnahme-Pille:** Unten am Bildschirm zeigt eine kleine Pille, dass Blitztext zuhört.
- **Verwerfen:** Escape und ✕ brechen eine Aufnahme ab, ohne etwas einzufügen.
- **Mikrofon je nach Deckel:** offen MacBook, zu iPhone, beides einstellbar. Die Aufnahme
  beginnt erst, wenn wirklich Ton ankommt.
- **Neue Oberfläche:** Menü und Einstellungen im dunklen Raycast-Look, Einstellungen in
  drei kurzen Reitern.
- **Neues Icon:** ein Blitz in der Schallwelle.
- **Neue OpenAI-Modelle:** `gpt-transcribe` und `gpt-6-luna`.

Details stehen unten in den Punkten 9 bis 15.

---

**Datum:** 2026-06-06

## Neue Funktionen

### 1. Zwischenablage-Verlauf (Clipboard History)

**Was:** Eine kompakte „Verlauf"-Sektion über dem „Beenden"-Button. Sie zeigt die
letzten 3 erzeugten Ergebnisse (Modus-Icon, Textvorschau, relativer Zeitstempel).
Ein Klick kopiert den Eintrag erneut in die Zwischenablage und quittiert mit einem
grünen „Kopiert ✓". Ein „Leeren"-Button verwirft den Verlauf.

**Warum:** Blitztext erzeugt laufend Text; oft will man ein vorheriges Ergebnis
nochmal einfügen, ohne es neu zu diktieren.

**Details:**
- Intern werden die letzten 10 Ergebnisse gehalten (angezeigt: 3).
- Direkte Wiederholungen werden nicht doppelt gespeichert.
- **Nur im Arbeitsspeicher** – beim Beenden ist der Verlauf weg. Bewusste
  Entscheidung, konsistent mit dem Sensibel-Daten-Ansatz der App
  (`ConcealedType`-Pasteboard). Kein diktierter Klartext auf der Platte.
- Aufgezeichnet wird an genau einer Stelle (`handleWorkflowOutput`), daher greift
  es automatisch für alle fünf Workflows.

**Dateien:** `BlitztextMac/Features/History/ClipboardHistoryItem.swift` (neu),
`BlitztextMac/App/AppState.swift`, `BlitztextMac/Features/MenuBar/MenuBarView.swift`

---

## Optik & Design

### 2. Frosted-Glass-Hintergrund mit adaptivem Akzent-Glow

**Was:** Der flache graue Menühintergrund wurde durch echtes Vibrancy-Glas
(`NSVisualEffectView`, Material `.popover`) ersetzt. Darüber liegt ein dezenter,
weicher Farbschimmer, der sich am Zustand orientiert: ruhiges Blau im Leerlauf
(Grün im lokalen Modus), Mode-Farbe bei Aktivität, Grün/Orange bei Erfolg/Fehler.
Während der Aufnahme atmet der Glow sanft (~1-s-Puls).

**Warum:** Mehr Tiefe und Wertigkeit; der Glow koppelt sich an die vorhandenen
Animationen und Mode-Farben, ohne aufdringlich zu sein. Passt sich automatisch
Hell-/Dunkelmodus an.

**Dateien:** `BlitztextMac/Views/VisualEffectBackground.swift` (neu),
`BlitztextMac/Features/MenuBar/MenuBarView.swift`

### 3. Neues Menüleisten-Icon und neues App-Icon

**Was:** Das Menüleisten-Icon ist jetzt ein schlichter Ring statt der Streifen.
Im Ruhezustand monochrom (passt sich der Menüleiste an), **beim Aufnehmen wird er
gelb und atmet** (flüssiger Sinus-Puls), bei Verarbeitung dezenter monochromer
Puls, bei Erfolg/Fehler kurzer Grün-/Orange-Ring. Das statische App-Icon wurde
passend dazu neu generiert: dunkler Squircle mit gelbem Ring und weichem Glow.

**Warum:** Das alte Icon gefiel optisch nicht; der Ring ist klarer, eleganter und
verbindet Menüleiste, App-Icon und den Aufnahme-Glow zu einer Bildsprache.

**Dateien:** `BlitztextMac/App/MenuBarStatusController.swift` (Renderer neu
geschrieben), `BlitztextMac/Resources/AppIcon.icns` und
`BlitztextMac/Resources/Assets.xcassets/AppIcon.appiconset/*` (neu generiert)

### 4. Aufgeräumte Kopfzeile

**Was:**
- Gelb-oranger Ring als Logo links neben dem Namen.
- „Blitztext" als Wortmarke (präsenter gesetzt).
- „macOS Preview" entfernt.
- Die „● Bereit"-Anzeige sitzt jetzt rechts neben dem Zahnrad (statt zentriert in
  einem eigenen, halbleeren Streifen).

**Warum:** Die Kopfzeile wirkte unruhig und hatte viel Leerraum; jetzt sitzt alles
aufgeräumt in einer Linie.

**Dateien:** `BlitztextMac/Features/MenuBar/MenuBarView.swift`

### 5. Selbstanpassende Popover-Größe

**Was:** Das Menü hatte eine fest verdrahtete Höhe (480 pt), wodurch bei wenig
Inhalt oben und unten leere Bänder entstanden. Jetzt umschließt das Popover seinen
Inhalt (`NSHostingController.sizingOptions = [.preferredContentSize]`) und wächst
bei mehr Inhalt (z. B. Verlauf) sanft mit.

**Warum:** Sauberer, kompakter Auftritt – besonders direkt nach dem Start.

**Dateien:** `BlitztextMac/App/BlitztextMacApp.swift`

---

## Build / Infrastruktur

### 6. iCloud-Codesign-Fix in `build.sh`

**Was:** Beim Bauen aus einem iCloud-Drive-Pfad scheiterte `codesign` mit
`resource fork, Finder information, or similar detritus not allowed`. Der Fix legt
sowohl die DerivedData als auch die lokale App-Kopie **außerhalb von iCloud** ab
und räumt vor dem Signieren erweiterte Attribute weg.

**Warum:** iCloud heftet Build-Artefakten erweiterte Attribute an, die `codesign`
ablehnt – schneller, als man sie entfernen kann. Ohne den Fix ist kein Build aus
dem iCloud-Ordner möglich.

**Hinweis:** Vor dem Build muss Xcode aktiv sein, z. B. via
`export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` oder einmalig
`sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`.

**Dateien:** `build.sh`

---

## Übersicht: geänderte und neue Dateien

| Datei | Art |
|---|---|
| `BlitztextMac/Features/History/ClipboardHistoryItem.swift` | neu |
| `BlitztextMac/Views/VisualEffectBackground.swift` | neu |
| `BlitztextMac/App/AppState.swift` | geändert |
| `BlitztextMac/App/BlitztextMacApp.swift` | geändert |
| `BlitztextMac/App/MenuBarStatusController.swift` | neu geschrieben |
| `BlitztextMac/Features/MenuBar/MenuBarView.swift` | geändert |
| `BlitztextMac/Resources/AppIcon.icns` | neu generiert |
| `BlitztextMac/Resources/Assets.xcassets/AppIcon.appiconset/*` | neu generiert |
| `build.sh` | geändert |

---

**Datum:** 2026-08-02

## Bugfix

### 7. Zwischenablage nach Auto-Paste wiederherstellen

**Was:** Bisher überschrieb der eingefügte Diktat-/Transkriptionstext dauerhaft
die Zwischenablage. Ein erneutes Cmd+V danach fügte den Blitztext-Output nochmal
ein, statt das, was vorher kopiert war. Jetzt wird der vorherige
Zwischenablage-Inhalt (alle Items/Typen, nicht nur reiner Text – auch Bilder,
RTF, Dateien etc.) vor dem Einfügen gesichert und nach dem simulierten Cmd+V
automatisch wiederhergestellt.

**Warum:** Ohne den Fix ging jeder vorher kopierte Inhalt beim nächsten Diktat
verloren – störend, wenn man kurz vorher z. B. einen Link oder Textbaustein
kopiert hatte.

**Details:**
- Sicherheitsnetz über `NSPasteboard.changeCount`: Hat sich die Zwischenablage
  zwischen Einfügen und Wiederherstellen geändert (z. B. weil währenddessen
  bewusst etwas Neues kopiert wurde), wird **nicht** überschrieben.
- Schlägt das automatische Einfügen fehl (keine Bedienungshilfen-Berechtigung,
  kein Zielfenster gefunden), bleibt der Diktat-Text bewusst auf der
  Zwischenablage – unverändertes Fallback-Verhalten zum manuellen Einfügen.

**Dateien:** `BlitztextMac/App/AppState.swift`

---

**Datum:** 2026-12-19 · **Version:** 1.6

### 8. Alternativ-Kürzel ohne fn-Taste

- Jede Aufnahmemethode hat ein zweites, frei belegbares Kürzel für externe
  Tastaturen (Vorbelegung `⌃⌥1` bis `⌃⌥5`). Die fn-Kürzel bleiben.
- Ändern unter Einstellungen → Anpassen → Tastenkürzel. Nötig ist `⌃`, `⌘` plus
  `⌥`/`⇧` (jeweils mit einer normalen Taste) oder eine F-Taste.
- Die Einstellungen zeigen das aktive Mikrofon. Fehlt eines, z. B. bei
  zugeklapptem MacBook, erscheint eine klare Meldung.

---

**Datum:** 2026-12-20 · **Version:** 1.7

### 9. Aufnahme-Pille am unteren Bildschirmrand

- Beim Aufnehmen erscheint unten mittig eine kleine dunkle Pille mit Symbol, Welle
  und ✕, optisch an Raycast angelehnt. Die Farbe zeigt den Modus, die Welle folgt
  der Stimme.
- Bei der Verarbeitung läuft eine ruhige graue Welle, danach kommt kurz „Fertig“
  oder die Fehlermeldung.
- Das Fenster nimmt dem Textfeld nie den Fokus. Ist das Menü offen, bleibt die Pille aus.

### 10. Escape und ✕ verwerfen die Aufnahme

- Bisher stoppte Escape nur, der Text wurde trotzdem eingefügt. Jetzt wird nichts
  transkribiert und nichts eingefügt, auch wenn die Aufnahmetaste noch gehalten wird.

### 11. Neue OpenAI-Modelle

- `whisper-1` → `gpt-transcribe`, `gpt-4o` und `gpt-4o-mini` → `gpt-6-luna`. OpenAI
  schaltet die alten Modelle am 26.02.2027 bzw. 14.01.2027 ab.
- Begriffe aus dem Wörterbuch gehen jetzt als `keywords[]` mit.

### Behoben

- Das Menüleisten-Icon zeigte während der Aufnahme „Verarbeitung“ statt des gelben Rings.

---

**Datum:** 2026-12-20 · **Version:** 1.8

### 12. Menü und Einstellungen im Raycast-Look

- Menü, Einstellungen und Pille teilen sich jetzt Farben, Flächen und Bausteine
  (`Views/BlitzTheme.swift`). Blitztext ist damit immer dunkel, auch im hellen Systemmodus.
- Das Menü ist eine kompakte Liste mit farbigen Symbolen und Tastenkappen. Einstellungen
  und Beenden liegen in einer Leiste am unteren Rand.
- Läuft eine Aufnahme im geöffneten Menü, gibt es „Verwerfen“ und „Stoppen und einfügen“.
- Die vier fast gleichen Aufnahme-Ansichten sind zu einer zusammengefasst
  (`Features/Workflows/WorkflowActiveView.swift`).
- Die Einstellungen haben eine feste Höhe und scrollen.

---

**Datum:** 2026-12-20 · **Version:** 1.9

### 13. Mikrofon je nach Deckel

- In den Einstellungen gibt es ein Mikrofon für „Deckel offen“ (Standard: MacBook) und eins für
  „Deckel zu“ (Standard: iPhone). Blitztext wählt bei jeder Aufnahme selbst.
- Das Standardmikrofon von macOS bleibt unverändert, andere Apps merken nichts.
- Ist das gewählte Mikrofon nicht da oder antwortet es nicht, kommt das nächste an die Reihe.
  Bei geschlossenem Deckel wird das interne Mikrofon nie genutzt. macOS meldet es dann zwar
  weiter als aktiv, es ist aber abgeschaltet.
- Solange ein Mikrofon noch verbindet, zeigt die Pille „Verbinde iPhone …“.
- Aufgenommen wird jetzt mit `AVCaptureSession` (`Services/MicrophoneCapture.swift`), weil
  `AVAudioRecorder` auf dem Mac immer das Standardgerät nimmt.

### 14. Neues Icon

- Blitz in der Schallwelle statt gelbem Ring, für App, Menüleiste und Menükopf.
- Die Form liegt in `Views/BlitzMark.swift`. `tools/app-icon/render.sh` erzeugt alle Größen neu.

---

**Datum:** 2026-12-20 · **Version:** 1.9.1

### 15. Einstellungen aufgeräumt

- Drei Reiter statt zwei: Allgemein (Mikrofon, Kürzel, lokaler Modus), Modi (Schreibstil,
  Anweisungen, Eigennamen) und System (Key, Rechte, Autostart, Entfernen).
- Jede Einstellung ist eine Zeile in einer Karte: Name links, Einstellung rechts.
- Beide Kürzel eines Modus stehen in derselben Zeile statt in zwei Listen.
- „Speichern“ gibt es nur noch beim API Key. Alles andere gilt sofort, wie bisher.
- Hinweise zu Installation und weiteren Kopien erscheinen nur, wenn etwas zu tun ist.

---

**Datum:** 2026-12-21 · **Version:** 1.9.2

### 16. Ruhigere Bewegung der Pille

- Die Pille kommt als kleiner Kreis von unten hoch und geht dann weich auf, zusammen rund
  0,7 Sekunden. Beim Verschwinden läuft es umgekehrt. Die Aufnahme startet wie bisher sofort.
- Das Tempo steht in `Views/RecordingPillView.swift` unter „Motion“.

# Zahnsinn – Die Dentallabor-Simulation

> Spieltitel: **Zahnsinn**. Projekt-, Repository- und Ordnername: `zahnsinn`. Der Titel erscheint im Hauptmenü, im Fenstertitel, im Web-Export (HTML-Titel, PWA-Name) und in der README.

## Vision

Ein First-Person-**Labor-Tycoon** in Low-Poly-Optik: Der Spieler arbeitet als Zahntechniker in einem kleinen Dentallabor, bearbeitet Aufträge von Zahnarztpraxen, verdient Geld und baut sein Labor Schritt für Schritt aus – neue Maschinen, Mitarbeiter, später Automatisierung.

**Zielgruppe:** Zahntechniker-Kollegen (zum Spaß, sie sollen sich wiedererkennen) und Laien/junge Leute/Patienten, die sehen wollen, was in einem Dentallabor eigentlich passiert.

**Ton:** Humorvoll, nimmt sich nicht zu ernst – aber die Arbeitsabläufe sind fachlich korrekt. Der Witz kommt aus Situationen, Namen und Kommentaren, nicht aus falscher Zahntechnik.

**Lehrfaktor:** Jede Station hat einen kurzen „So ist das in echt“-Infotext, damit Laien nebenbei lernen, was ein Zahntechniker macht.

## Technik (verbindlich)

- **Engine:** Godot 4 (aktuelle stabile Version, mindestens 4.6), **Standard-Build ohne .NET**
- **Sprache:** **GDScript mit durchgängiger statischer Typisierung** (`var geld: int = 0`, `func foo(x: float) -> void:`). Der Projektinhaber kommt aus C# – typisierter, klar strukturierter Code ist ausdrücklich erwünscht. Kein C#, da C#-Projekte in Godot 4 nicht ins Web exportiert werden können.
- **Renderer:** `Compatibility` (wegen Web-Export). Keine Features verwenden, die nur unter Forward+/Mobile funktionieren.
- **Zielplattformen:** Windows, Linux, **Web (HTML5, single-threaded, als PWA)**. Der Web-Export muss von Anfang an funktionieren und wird regelmäßig getestet.
- **Physik:** Standard von Godot (Jolt), aber sparsam einsetzen – das Spiel braucht kaum Physik.
- **Repository:** GitHub. Web-Build wird per GitHub Actions gebaut und auf GitHub Pages veröffentlicht.

## Sprache

- **Spieltexte:** Deutsch. Alle sichtbaren Texte trotzdem über Godots Übersetzungssystem (`tr()` + CSV unter `localization/`), damit später Englisch ergänzt werden kann.
- **Code-Kommentare, Doku, Commit-Messages:** Deutsch.
- **Bezeichner im Code:** Englisch (`OrderManager`, `start_day()`), damit es zur Godot-API passt.

## Spielablauf (Kern-Loop)

Ein **Arbeitstag** läuft von 07:00 bis 16:00 Spielzeit (Standard: 1 echte Sekunde = 1 Spielminute, konfigurierbar). Morgens kommen Aufträge rein, der Spieler arbeitet sie an Stationen ab, abends gibt es eine **Tagesstatistik** (erledigte Aufträge, Umsatz, Kosten, Reklamationen, Ruf) und danach den **Ausbau-Bildschirm**, in dem man Geld für Maschinen, Upgrades und Mitarbeiter ausgibt.

Maschinen laufen parallel in Spielzeit weiter – während der Sinterofen arbeitet, kann der Spieler den nächsten Auftrag konstruieren. Daraus entsteht die Tycoon-Planung.

### Arbeitsablauf: Vollanatomische Zirkonkrone (erster und vorerst einziger Auftragstyp)

| # | Station | Werkstück vorher → nachher | Bemerkung |
|---|---------|---------------------------|-----------|
| 1 | Auftragseingang (PC/Postfach) | – → `SCAN` | Digitaler Intraoralscan kommt rein. Analoge Abdrücke/Gipsmodelle erst später. |
| 2 | CAD-Arbeitsplatz | `SCAN` → `DESIGN` | Krone konstruieren |
| 3 | CAM + Fräsmaschine | `DESIGN` → `MILLED` | Rohling (Farbe, Höhe) wählen, Krone im Rohling platzieren, fräsen (dauert) |
| 4 | Ausarbeitungsplatz | `MILLED` → `FINISHED_GREEN` | Krone aus dem Rohling heraustrennen, Stege versäubern (ungesintert = „Weißling“) |
| 5 | Sinterofen | `FINISHED_GREEN` → `SINTERED` | Dauert lange, Ofen fasst mehrere Arbeiten |
| 6 | Mal- & Glasurplatz + Glanzbrand | `SINTERED` → `GLAZED` | Bemalen, glasieren, Brand im Keramikofen |
| 7 | Kontrolle & Versand | `GLAZED` → `SHIPPED` | Qualität prüfen, verpacken, Lieferschein → Geld + Ruf |

**Phase 1: Stationen werden nur „benutzt“** (Interaktion → kurze Wahl/Bestätigung → Fortschrittsbalken). Die Architektur muss aber erlauben, jede Station später durch ein detailliertes Minispiel zu ersetzen, ohne den Rest anzufassen.

### Fachliche Korrektheit

Der Projektinhaber ist Zahntechniker. **Bei fachlichen Unklarheiten nicht raten, sondern nachfragen** oder eine `TODO(fachlich):`-Notiz hinterlassen. Lieber vereinfachen als falsch darstellen.

## Humor & Namen

- **Nur Fantasienamen**, keine echten Marken (keine echten Fräsmaschinen-, Material-, Ofen- oder Softwarehersteller).
- Wortspiele und liebevolle Übertreibung aus dem Laboralltag sind erwünscht. Beispiele für den Stil:
  - Sinterofen „Sinter-Klaus 2000“, Fräsmaschine „Fräsident“, CAD-Software „KronCAD Pro“
  - Praxen: „Zahnarztpraxis Dr. Bohrmann“, „Praxis Dr. Karies & Kollegen“, „Dentalzentrum Lückenlos“
  - Zahnarzt-Anrufe: „Kann die Krone bis 14 Uhr da sein? Der Patient sitzt schon.“
- Humor nie auf Kosten der fachlichen Richtigkeit.

## Architektur

### Ordnerstruktur

```
res://
  autoload/        # Globale Singletons
  data/            # .tres-Ressourcen (Aufträge, Materialien, Maschinen, Praxen)
  scenes/
    player/
    stations/      # Eine Szene pro Station, erben von station.tscn
    items/         # Werkstücke
    lab/           # Laborraum(e)
    ui/            # HUD, Auftragstafel, Tagesabschluss, Shop
  scripts/
    resources/     # class_name-Definitionen für Custom Resources
    components/    # Wiederverwendbare Komponenten (Interactable usw.)
  localization/
  tests/
```

### Autoloads

- `EventBus` – globale Signale (`order_received`, `order_completed`, `day_started`, `day_ended`, `money_changed` …). Systeme sprechen über Signale miteinander, nicht über direkte Referenzen.
- `TimeManager` – Spielzeit, Tagesbeginn/-ende, Pause, Zeitfaktor.
- `GameState` – Geld, Ruf, Tag, gekaufte Ausstattung, Mitarbeiter.
- `OrderManager` – erzeugt Aufträge, verwaltet Status und Deadlines.
- `SaveManager` – Speichern/Laden nach `user://` (JSON). Muss im Web funktionieren (Godot nutzt dort IndexedDB).

### Datengetrieben

Inhalte als **Custom Resources** (`class_name … extends Resource`), nicht hartkodiert:
- `OrderTypeData` (z. B. Zirkonkrone: Ablauf-Schritte, Grundpreis, Zeitbedarf)
- `MaterialData` (Rohlinge: Name, Farbe, Höhe, Preis)
- `StationData` (Name, Dauer, erlaubte Eingangs-/Ausgangszustände, Infotext „So ist das in echt“)
- `MachineData` (Kaufpreis, Geschwindigkeit, Kapazität, Upgrades)
- `PracticeData` (Zahnarztpraxen: Name, Ansprüche, Zahlungsmoral, Humor-Sprüche)

Neue Auftragstypen und Maschinen sollen später möglichst nur über neue `.tres`-Dateien entstehen.

### Interaktion

- Spieler: `CharacterBody3D` mit Maus-Look, WASD, Sprinten optional. Maus im Spiel gefangen, `Esc` gibt sie frei/öffnet Pause.
- `RayCast3D` aus der Kamera; alles Interaktive hat eine `Interactable`-Komponente mit `get_prompt() -> String` und `interact(player) -> void`. HUD zeigt z. B. „[E] Krone in Sinterofen legen“.
- Der Spieler trägt **ein Werkstück** gleichzeitig in der Hand (Tablett/Auftragskiste mit Auftragsnummer).
- `Workpiece` hält: Auftrags-ID, Zustand (Enum siehe Tabelle), Qualität (0–100).
- Jede Station erbt von einer gemeinsamen `Station`-Basis: prüft Eingangszustand, verarbeitet (sofort oder über Zeit), gibt Ausgangszustand zurück, zeigt Fortschritt über einer 3D-Anzeige an. Maschinen arbeiten weiter, wenn der Spieler weggeht.

### UI

HUD (Uhrzeit, Tag, Geld, Ruf, Hand-Inhalt, Interaktionshinweis), Auftragstafel an der Wand (offene Aufträge mit Deadline), Tagesabschluss-Statistik, Ausbau-Shop, Pausenmenü. Schlicht, gut lesbar, auch bei kleinen Browserfenstern.

## Grafik

- **Rund, warm und fröhlich.** Weiche Low-Poly-Modelle mit Eckpunktfarben aus dem Baukasten `SoftMeshBuilder`; Generatoren in `tools/` (`build_soft_models.gd`, `build_textures.py`). Farbwelt: Mint, Creme, Zahnfleischrosa, Honigholz, Petrol.
- Oberfläche über das Projekt-Theme `scenes/ui/soft_theme.tres` (Typvariationen wie `MainButton`, `Card`, `HudPill`) statt einzelner Farb-Überschreibungen.
- Eigene Modelle bevorzugt, sonst CC0-Assets (z. B. Kenney). Externe Assets immer mit Lizenz in `CREDITS.md` vermerken.
- Performance-Ziel: flüssig im Browser auf einem durchschnittlichen Laptop.

## Code-Regeln

- Statische Typisierung überall; Warnungen für untypisierte Deklarationen im Projekt aktivieren.
- `snake_case` für Dateien/Funktionen/Variablen, `PascalCase` für `class_name`.
- Keine Magic Numbers – Werte in Resources oder benannte Konstanten.
- Signale statt `get_node("../../..")`-Ketten.
- Kleine, fokussierte Skripte; eine Verantwortung pro Skript.
- Reine Spiellogik (Aufträge, Geld, Zeitberechnung) so schreiben, dass sie ohne Szene testbar ist; Tests mit **GUT** unter `res://tests/`.

## Arbeitsweise für Claude Code

- Arbeite nach `docs/ROADMAP.md`, Etappe für Etappe. Hake erledigte Punkte dort ab.
- Nach jedem Schritt muss das Spiel starten. Prüfe mit `godot --headless --import` bzw. `godot --headless --quit` auf Skriptfehler; ist kein Godot installiert, lade die passende Linux-Version (Standard, nicht .NET) herunter.
- Kleine, thematisch saubere Commits mit deutschen Commit-Messages.
- Vor größeren Architekturentscheidungen oder fachlichen Unklarheiten: kurz nachfragen.
- Keine Features aus späteren Etappen vorziehen – aber die Architektur so bauen, dass sie möglich bleiben.

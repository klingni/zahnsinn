# Zahnsinn – Die Dentallabor-Simulation

Ein First-Person-**Labor-Tycoon** in Low-Poly-Optik: Du arbeitest als Zahntechniker in einem kleinen Dentallabor, bearbeitest Aufträge von Zahnarztpraxen, verdienst Geld und baust dein Labor Schritt für Schritt aus.

Humorvoll, aber fachlich korrekt – und nebenbei erfährst du, was in einem echten Dentallabor passiert.

▶ **Im Browser spielen:** https://klingni.github.io/zahnsinn/

> Das Spiel ist in einer frühen Entwicklungsphase. Den aktuellen Stand zeigt die [Roadmap](docs/ROADMAP.md).

## Spielablauf

Morgens gehen Aufträge ein, Eilaufträge rufen am Vormittag an. Jede Krone läuft durch sieben Stationen – vom Scan bis zum Versand. Abends gibt es die Tagesstatistik (Umsatz, Material, Miete, Strom, Ruf) und danach den Ausbau-Shop. Gespeichert wird automatisch zu Beginn jedes Tages, auch im Browser.

Im Shop lassen sich auch Mitarbeiter einstellen (Azubi, Geselle, Meister). Sie arbeiten selbstständig, tragen die Arbeitskisten von Station zu Station und erledigen Eilaufträge zuerst. Später automatisieren Rohlingwechsler und Auftrags-Autopilot das Labor, und ein Anbau schafft Platz für weitere Arbeitsplätze.

Manche Praxen schicken statt eines Scans einen Abdruck: Der wird desinfiziert, die Sockelplatte gebohrt und gepinnt, dann wird mit Superhart- bzw. Hartgips ausgegossen (Pulver abwiegen, Wasser abmessen, im Vakuum anrühren, auf dem Rüttler gießen), getrimmt, das Sägemodell gesägt, die Präparationsgrenze freigelegt und das Modell im Laborscanner digitalisiert. Mit dem 3D-Drucker kommen gedruckte Aufbissschienen dazu. Alle Modellarbeiten macht man dabei direkt am Tisch mit den eigenen Händen ([E] halten, Maus oder Finger dosiert, [F] fertig, [Q] weggehen). Kurze Minispiele (Krone in der Ronde platzieren, Farbnahme) bestimmen die Qualität; sie lassen sich im Pausenmenü abschalten. Ab und zu passiert etwas: Stromausfall, Fräserbruch, Lieferverzug – oder ein Zahnarzt steht persönlich in der Tür.

Wer neu anfängt, wird am ersten Tag von Meister Zahnrad durch eine komplette Krone geführt (im Hauptmenü abwählbar). Das Spiel gibt es auf Deutsch und Englisch; Lautstärke, Maus-Empfindlichkeit, Schatten und 3D-Auflösung lassen sich in den Einstellungen anpassen.

## Steuerung

| Taste | Aktion |
|-------|--------|
| `W` `A` `S` `D` / Pfeiltasten | Laufen |
| Maus | Umsehen |
| `E` / linke Maustaste | Benutzen |
| `Q` | Werkstück ablegen |
| `I` | Infotext „So ist das in echt“ zur Station |
| `Tab` | Auftragstafel |
| `Esc` / `P` | Pause (dort auch Zeitfaktor, Minispiele an/aus, Einstellungen) |

Auf Smartphone und Tablet erscheint automatisch eine Touch-Steuerung (am besten im Querformat): Joystick links zum Laufen, Wischen rechts zum Umsehen, Knöpfe für Benutzen, Ablegen, Info, Auftragstafel und Pause. In den Einstellungen lässt sie sich auch fest an- oder ausschalten.

## Entwicklung

### Voraussetzungen

- [Godot 4.8](https://godotengine.org/download) (Standard-Version, **nicht** .NET)
- Für Exporte: die passenden Export-Templates (im Editor unter *Editor → Export-Vorlagen verwalten*)

### Starten

```bash
godot --path .            # Spiel starten
godot --editor --path .   # Editor öffnen
```

### Tests

Die Tests nutzen [GUT](https://github.com/bitwes/Gut) und liegen unter `tests/`.

```bash
godot --headless -s addons/gut/gut_cmdln.gd -gexit
```

### Exportieren

Export-Presets für Web, Linux und Windows sind in `export_presets.cfg` angelegt. Die Ausgaben landen unter `build/`.

### Versionsnummer

Unten rechts im Hauptmenü und im Pausenmenü steht die Versionsnummer, z. B. `0.6.53`. Die ersten beiden Zahlen (Etappe) stehen in `project.godot`, die letzte ist die Anzahl der Commits und wird beim Veröffentlichen automatisch eingetragen (`tools/stamp_version.sh`). Lokal steht dort `dev`. Im Browser vergleicht das Spiel seine Nummer mit `version.json` auf dem Server und meldet, wenn noch eine alte Fassung aus dem Zwischenspeicher läuft.

```bash
godot --headless --export-release "Web" build/web/index.html
```

Bei jedem Push auf `main` baut eine GitHub Action den Web-Export und veröffentlicht ihn auf GitHub Pages (Repository-Einstellungen → *Pages* → Quelle: *GitHub Actions*).

## Projektstruktur

```
autoload/     Globale Singletons (EventBus, TimeManager, GameState, OrderManager, SaveManager, Settings, SoundBoard)
data/         Inhalte als .tres-Ressourcen
scenes/       Spieler, Stationen, Werkstücke, Labor, UI
scripts/      Custom-Resource-Klassen und Komponenten
localization/ Übersetzungen (CSV)
tests/        GUT-Tests
audio/        Geräusche (erzeugt mit tools/generate_sounds.py)
tools/        Generatoren für Geräusche und Low-Poly-Modelle
docs/         Roadmap
```

## Lizenz & Credits

Verwendete Fremd-Assets und Bibliotheken stehen in [CREDITS.md](CREDITS.md).

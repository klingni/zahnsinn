# Zahnsinn – Roadmap

Grundsatz: Jede Etappe endet mit einem spielbaren Stand, der auf Windows, Linux und im Browser läuft.

---

## Etappe 0 – Projektgrundlage

- [x] Godot-4-Projekt „Zahnsinn“ (Standard-Build, GDScript) anlegen, Renderer auf `Compatibility`
- [x] Ordnerstruktur laut `CLAUDE.md`, `.gitignore` und `.gitattributes` für Godot
- [x] Projekteinstellungen: statische Typisierung erzwingen (Warnungen für untypisierte Deklarationen), Eingabe-Aktionen (`move_*`, `interact`, `drop`, `pause`, `open_orders`)
- [x] Autoloads als leere Gerüste: `EventBus`, `TimeManager`, `GameState`, `OrderManager`, `SaveManager`
- [x] Export-Presets: Windows, Linux, Web (single-threaded, PWA aktiviert)
- [x] GitHub Action: Web-Build exportieren und auf GitHub Pages veröffentlichen
- [x] GUT als Test-Framework einbinden, ein Beispieltest läuft headless
- [x] `README.md` (Was ist das, wie starten, Link zur Web-Version) und `CREDITS.md`

**Fertig, wenn:** Ein leerer Raum mit Boden startet lokal und ist über GitHub Pages im Browser erreichbar.

---

## Etappe 1 – Vertical Slice: Eine Zirkonkrone von Anfang bis Ende

Ziel: Ein kompletter Auftrag lässt sich in einem Arbeitstag durchspielen.

### Spieler & Raum
- [x] First-Person-Controller (WASD, Maus-Look, `Esc` = Pause/Maus freigeben)
- [x] Laborraum als Platzhalter (Low-Poly-Boxen): Eingangs-PC, CAD-Platz, Fräsmaschine, Ausarbeitungsplatz, Sinterofen, Mal-/Glasurplatz mit Keramikofen, Kontroll-/Versandtisch, Auftragstafel an der Wand
- [x] Interaktionssystem: RayCast, `Interactable`-Komponente, HUD-Hinweis „[E] …“
- [x] Werkstück tragen/ablegen (ein Werkstück gleichzeitig)

### Daten
- [x] Custom Resources: `OrderTypeData`, `StationData`, `MaterialData`, `PracticeData`
- [x] `zirkonkrone.tres` mit den 7 Ablaufschritten aus `CLAUDE.md`
- [x] 2–3 Zirkonrohlinge (verschiedene Farben/Höhen) als `MaterialData`
- [x] 3 fiktive Zahnarztpraxen mit Namen und je 2 Humor-Sprüchen

### Stationen (nur „benutzen“)
- [x] `Station`-Basisklasse: Eingangszustand prüfen, Bearbeitungszeit in Spielzeit, Ausgangszustand, 3D-Fortschrittsanzeige, Infotext „So ist das in echt“ per Taste einblendbar
- [x] Auftragseingang: Auftrag annehmen → Werkstück `SCAN` erscheint
- [x] CAD: kurze Bearbeitung → `DESIGN`
- [x] Fräsmaschine: Rohling auswählen (einfaches Menü), Fräsen läuft selbstständig → `MILLED`; falsche Rohlingsfarbe senkt die Qualität
- [x] Ausarbeitung → `FINISHED_GREEN`
- [x] Sinterofen: lange Laufzeit, mehrere Plätze → `SINTERED`
- [x] Malen/Glasieren + Glanzbrand → `GLAZED`
- [x] Kontrolle & Versand → `SHIPPED`, Geld + Ruf werden gutgeschrieben

### Tag & Abschluss
- [x] `TimeManager`: Tag 07:00–16:00, Uhr im HUD, Zeitfaktor einstellbar
- [x] Morgens 1–2 Aufträge mit Deadline auf der Auftragstafel
- [x] Tagesende: Statistik-Bildschirm (erledigte Aufträge, Umsatz, Materialkosten, Ruf-Änderung) → „Nächster Tag“
- [x] Alle Texte über `tr()` und `localization/de.csv`

### Tests
- [x] Unit-Tests für Zustandsübergänge des Werkstücks, Preis-/Qualitätsberechnung, Tageszeit

**Fertig, wenn:** Ich durchs Labor laufe, eine Zirkonkrone vom Scan bis zum Versand bringe, abends die Statistik sehe – lokal und im Browser.

---

## Etappe 2 – Wirtschaft & Ausbau

- [x] Mehrere Aufträge parallel, Deadlines, Eilaufträge mit Aufpreis
- [x] Ruf beeinflusst Anzahl/Qualität neuer Aufträge
- [x] Reklamationen bei schlechter Qualität oder verpasster Deadline (mit Humor-Anruf)
- [x] Ausbau-Shop am Abend: zweite Fräsmaschine, schnellerer Sinterofen, größere Ofenkapazität, Rohling-Lager
- [x] Laufende Kosten (Miete, Strom, Material)
- [x] Speichern/Laden (auch im Browser)
- [x] Hauptmenü

## Etappe 3 – Mitarbeiter & Automatisierung

- [x] Mitarbeiter einstellen (Azubi, Geselle, Meister) mit Gehalt und Fähigkeiten
- [x] Mitarbeiter übernehmen Stationen selbstständig (einfache NPCs, die zwischen Stationen laufen)
- [x] Automatisierung: z. B. Fräsmaschine mit Rohlingwechsler, Auftragseingang mit Auto-Zuweisung
- [x] Labor vergrößern (zusätzliche Räume freischalten)

## Etappe 4 – Mehr Zahntechnik

- [x] Weitere Auftragstypen (z. B. Lithiumdisilikat-Krone, Brücken, Schienen, Prothetik) – umgesetzt: gedruckte Aufbissschiene; weitere bewusst später
- [x] Analoger Weg: Abdruck → Gipsmodell → Sägemodell → Scan
- [x] Stationen nach und nach als echte Minispiele (Gips anmischen, Rohling einspannen, Farbbestimmung mit Farbskala, Fräserverschleiß)
- [x] Zufallsereignisse (Stromausfall, Fräser bricht, Lieferverzug beim Material, Zahnarzt steht persönlich in der Tür)

## Etappe 5 – Feinschliff

- [x] Eigene Low-Poly-Modelle, Sounds (Fräsgeräusch, Ofen-Piepen, Telefon)
- [x] Tutorial / erster Arbeitstag mit Anleitung
- [x] Englische Übersetzung
- [x] Einstellungen (Grafik, Maus-Empfindlichkeit, Lautstärke)

## Etappe 6 – Modellherstellung im Detail

Analoger Weg Schritt für Schritt, fachlich abgestimmt (Zeiser-System, Superhartgips Typ 4 für das Sägemodell, Hartgips für Gegenkiefer und Situationsmodelle).

### 6a – Gips und Situationsmodell
- [x] Abformung desinfizieren (Desinfektionsbad, Einwirkzeit läuft nebenher)
- [x] Gipsarten als Material: Superhartgips (20–22 ml/100 g), Hartgips (30 ml/100 g)
- [x] Minispiel-Ketten: mehrere kurze Minispiele hintereinander an einer Station
- [x] Gipsplatz: Pulver abwiegen, Wasser abmessen, im Vakuum anrühren, auf dem Rüttler ausgießen (Blasen im Stumpf → neu ausgießen)
- [x] Nasstrimmer: Modelle trimmen (Sägemodell nur Außenkontur)
- [x] Neue Stationen im Labor, Azubi darf alle Gipsarbeiten
- [x] Handgriffe direkt in 3D am Arbeitsplatz statt als Karte
  - [x] Probe: Wasser abmessen, Pulver abwiegen (Arbeitsansicht mit eigenen Händen, PC und Handy)
  - [x] Anmischen (einstreuen, einsumpfen, vorspateln, Vakuum), Ausgießen in Portionen, Trimmen mit beiden Händen

### 6b – Zeiser-Sägemodell
- [x] Pinbohrgerät: Löcher in die Zeiser-Platte bohren, 2 Pins pro Segment (vor dem Ausgießen)
- [x] Segmente bis zur Platte sägen
- [x] Präparationsgrenze freilegen (ohne Anzeichnen, ohne Stumpflack)

### 6c – Artikulator
- [ ] Modelle mit Zeiser-Platten und Bissregistrat einartikulieren, danach scannen

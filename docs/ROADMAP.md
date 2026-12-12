# Zahnsinn – Roadmap

Grundsatz: Jede Etappe endet mit einem spielbaren Stand, der auf Windows, Linux und im Browser läuft.

---

## Etappe 0 – Projektgrundlage

- [x] Godot-4-Projekt „Zahnsinn“ (Standard-Build, GDScript) anlegen, Renderer auf `Compatibility`
- [x] Ordnerstruktur laut `CLAUDE.md`, `.gitignore` und `.gitattributes` für Godot
- [x] Projekteinstellungen: statische Typisierung erzwingen (Warnungen für untypisierte Deklarationen), Eingabe-Aktionen (`move_*`, `interact`, `drop`, `pause`, `open_orders`)
- [x] Autoloads als leere Gerüste: `EventBus`, `TimeManager`, `GameState`, `OrderManager`, `SaveManager`
- [x] Export-Presets: Windows, Linux, Web (single-threaded, PWA aktiviert)
- [x] GitHub Action: Web-Build exportieren und auf GitHub Pages veröffentlichen _(lokal fertig; Live-Test steht aus: Push + Pages-Quelle „GitHub Actions“)_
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

- [ ] Mehrere Aufträge parallel, Deadlines, Eilaufträge mit Aufpreis
- [ ] Ruf beeinflusst Anzahl/Qualität neuer Aufträge
- [ ] Reklamationen bei schlechter Qualität oder verpasster Deadline (mit Humor-Anruf)
- [ ] Ausbau-Shop am Abend: zweite Fräsmaschine, schnellerer Sinterofen, größere Ofenkapazität, Rohling-Lager
- [ ] Laufende Kosten (Miete, Strom, Material)
- [ ] Speichern/Laden (auch im Browser)
- [ ] Hauptmenü

## Etappe 3 – Mitarbeiter & Automatisierung

- [ ] Mitarbeiter einstellen (Azubi, Geselle, Meister) mit Gehalt und Fähigkeiten
- [ ] Mitarbeiter übernehmen Stationen selbstständig (einfache NPCs, die zwischen Stationen laufen)
- [ ] Automatisierung: z. B. Fräsmaschine mit Rohlingwechsler, Auftragseingang mit Auto-Zuweisung
- [ ] Labor vergrößern (zusätzliche Räume freischalten)

## Etappe 4 – Mehr Zahntechnik

- [ ] Weitere Auftragstypen (z. B. Lithiumdisilikat-Krone, Brücken, Schienen, Prothetik)
- [ ] Analoger Weg: Abdruck → Gipsmodell → Sägemodell → Scan
- [ ] Stationen nach und nach als echte Minispiele (Gips anmischen, Rohling einspannen, Farbbestimmung mit Farbskala, Fräserverschleiß)
- [ ] Zufallsereignisse (Stromausfall, Fräser bricht, Lieferverzug beim Material, Zahnarzt steht persönlich in der Tür)

## Etappe 5 – Feinschliff

- [ ] Eigene Low-Poly-Modelle, Sounds (Fräsgeräusch, Ofen-Piepen, Telefon)
- [ ] Tutorial / erster Arbeitstag mit Anleitung
- [ ] Englische Übersetzung
- [ ] Einstellungen (Grafik, Maus-Empfindlichkeit, Lautstärke)

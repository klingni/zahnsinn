class_name MaterialData
extends Resource
## Ein Rohling (z. B. Zirkonronde) mit Farbe, Höhe und Preis.

@export var id: StringName = &""
## Übersetzungsschlüssel des Namens.
@export var display_name: String = ""
## Zahnfarbe nach gängiger Farbskala, z. B. „A2“.
@export var shade: String = ""
@export_range(8, 40, 1, "suffix:mm") var height_mm: int = 14
## Materialkosten pro gefräster Einheit in Euro.
@export_range(0, 1000, 1, "suffix:€") var cost_per_unit: int = 0
## Anzeigefarbe für Platzhalter-Modelle.
@export var preview_color: Color = Color.WHITE

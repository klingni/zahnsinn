class_name UpgradeData
extends Resource
## Eine Ausbaustufe aus dem Shop: neue Maschine, schnellere Maschine,
## mehr Kapazität oder zusätzliche Rohlinge.
##
## Stationen mit `Station.required_upgrade` erscheinen erst nach dem Kauf.

@export var id: StringName = &""
## Übersetzungsschlüssel des Namens.
@export var display_name: String = ""
## Übersetzungsschlüssel der Beschreibung.
@export_multiline var description: String = ""
@export_range(0, 100000, 10, "suffix:€") var price: int = 0
## `StationData.id` der Station, deren Werte sich ändern (leer = keine).
@export var target_station: StringName = &""
## Faktor auf die Maschinenzeit (0.6 = 40 % schneller).
@export_range(0.1, 1.0, 0.05) var machine_speed_factor: float = 1.0
## Zusätzliche Plätze an der Zielstation.
@export_range(0, 20) var capacity_bonus: int = 0
## Rohlinge, die erst mit diesem Ausbau verfügbar sind.
@export var unlocks_materials: Array[MaterialData] = []

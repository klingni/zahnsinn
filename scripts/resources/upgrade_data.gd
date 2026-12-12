class_name UpgradeData
extends Resource
## Eine Ausbaustufe aus dem Shop: neue Maschine, schnellere Maschine,
## mehr Kapazität, zusätzliche Rohlinge, Automatisierung oder ein neuer Raum.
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
## Kann erst gekauft werden, wenn dieser Ausbau vorhanden ist (z. B. Nebenraum).
@export var requires: UpgradeData

@export_group("Automatisierung")
## Faktor auf die Handarbeitszeit (0 = keine Handarbeit mehr nötig).
@export_range(0.0, 1.0, 0.05) var manual_time_factor: float = 1.0
@export var enables_sequential: bool = false
@export var enables_auto_material: bool = false
@export var enables_auto_accept: bool = false

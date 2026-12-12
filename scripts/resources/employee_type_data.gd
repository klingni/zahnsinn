class_name EmployeeTypeData
extends Resource
## Eine Mitarbeiter-Qualifikation (Azubi, Geselle, Meister): Gehalt,
## erlaubte Stationen, Arbeitstempo und Qualität.

@export var id: StringName = &""
## Übersetzungsschlüssel der Bezeichnung.
@export var display_name: String = ""
## Übersetzungsschlüssel der Beschreibung im Shop.
@export_multiline var description: String = ""
@export_range(0, 1000, 5, "suffix:€/Tag") var salary_per_day: int = 0
## `StationData.id` der Stationen, an denen dieser Mitarbeiter arbeiten darf
## (leer = alle).
@export var allowed_stations: Array[StringName] = []
## Arbeitstempo bei Handarbeit (1.0 = so schnell wie der Spieler).
@export_range(0.1, 3.0, 0.05) var work_speed: float = 1.0
## Qualitätsabzug pro handwerklichem Schritt (`StationData.is_craft_step`).
@export_range(0, 50) var quality_penalty_per_craft_step: int = 0
## Farbe der Arbeitskleidung (Platzhalter-Figur).
@export var color: Color = Color.WHITE
## Vornamen, aus denen beim Einstellen gewählt wird.
@export var name_pool: PackedStringArray = PackedStringArray()


func can_work_at(station_id: StringName) -> bool:
	return allowed_stations.is_empty() or allowed_stations.has(station_id)

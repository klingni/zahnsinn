class_name OrderTypeData
extends Resource
## Ein Auftragstyp (z. B. vollanatomische Zirkonkrone) mit seinem Arbeitsablauf.

@export var id: StringName = &""
## Übersetzungsschlüssel des Namens.
@export var display_name: String = ""
## Grundpreis in Euro, den die Praxis bezahlt.
@export_range(0, 10000, 1, "suffix:€") var base_price: int = 0
## Aufpreis für Eilaufträge in Prozent.
@export_range(0, 200, 5, "suffix:%") var rush_surcharge_percent: int = 50
## Wie häufig Praxen welche Zahnfarbe bestellen (relative Gewichte).
@export var shade_weights: Dictionary[String, int] = {}
## Arbeitsschritte in Reihenfolge. Ausgang eines Schritts = Eingang des nächsten.
@export var steps: Array[StationData] = []


## Liefert den Zustand nach dem Schritt, der `current` als Eingang hat, sonst -1.
func get_next_state(current: Workpiece.State) -> int:
	for step: StationData in steps:
		if step.input_state == current:
			return step.output_state
	return -1


func has_step(step: StationData) -> bool:
	return steps.has(step)


## Summe aller Bearbeitungszeiten in Spielminuten (ohne Laufwege).
func get_total_minutes() -> float:
	var total: float = 0.0
	for step: StationData in steps:
		total += step.get_total_minutes()
	return total

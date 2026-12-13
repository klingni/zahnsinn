class_name OrderTypeData
extends Resource
## Ein Auftragstyp (z. B. vollanatomische Zirkonkrone) mit seinem Arbeitsablauf.

@export var id: StringName = &""
## Übersetzungsschlüssel des Namens.
@export var display_name: String = ""
## Übersetzungsschlüssel des Kurznamens (Auftragstafel), z. B. „Zirkonkrone“.
@export var short_name: String = ""
## Grundpreis in Euro, den die Praxis bezahlt.
@export_range(0, 10000, 1, "suffix:€") var base_price: int = 0
## Aufpreis für Eilaufträge in Prozent.
@export_range(0, 200, 5, "suffix:%") var rush_surcharge_percent: int = 50
## Wie häufig Praxen welche Zahnfarbe bestellen (relative Gewichte).
@export var shade_weights: Dictionary[String, int] = {}
## Arbeitsschritte in Reihenfolge (digitaler Weg, Auftrag kommt als Scan).
## Ausgang eines Schritts = Eingang des nächsten. Mehrere Auftragstypen
## können verschiedene Schritte derselben Station (gleiche `id`) nutzen.
@export var steps: Array[StationData] = []
## Analoger Weg: Diese Schritte ersetzen den ersten Schritt (Auftragseingang),
## wenn die Praxis einen Abdruck schickt. Der letzte muss `SCAN` erzeugen.
## Leer = nur digital möglich.
@export var analog_steps: Array[StationData] = []
## Aufpreis für die Modellherstellung, wenn ein Abdruck kommt.
@export_range(0, 1000, 1, "suffix:€") var analog_surcharge: int = 0
## Wie häufig dieser Auftragstyp im Vergleich zu anderen bestellt wird.
@export_range(0, 100) var order_weight: int = 10
## Wird erst bestellt, wenn dieser Ausbau gekauft wurde (z. B. 3D-Drucker).
@export var required_upgrade: UpgradeData
## Mögliche Zähne bzw. Kiefer nach FDI (01 = Oberkiefer, 02 = Unterkiefer).
@export var teeth: Array[int] = []
## Hat eine Zahnfarbe (Kronen ja, klare Schienen nein).
@export var uses_shade: bool = true
## Anteil der Aufträge, bei denen der Patient zur Farbnahme ins Labor kommt.
@export_range(0.0, 1.0, 0.05) var shade_in_lab_chance: float = 0.0


## Alle Schritte des Auftrags, digital oder analog.
func get_route(analog: bool) -> Array[StationData]:
	if not analog or analog_steps.is_empty() or steps.is_empty():
		return steps
	var route: Array[StationData] = analog_steps.duplicate()
	route.append_array(steps.slice(1))
	return route


func can_be_analog() -> bool:
	return not analog_steps.is_empty()


## Summe aller Bearbeitungszeiten in Spielminuten (ohne Laufwege).
func get_total_minutes(analog: bool = false) -> float:
	var total: float = 0.0
	for step: StationData in get_route(analog):
		total += step.get_total_minutes()
	return total

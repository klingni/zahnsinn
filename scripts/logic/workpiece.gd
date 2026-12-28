class_name Workpiece
extends RefCounted
## Ein Werkstück (Auftragskiste) mit Auftrags-ID, Bearbeitungszustand und Qualität.
##
## Welche Zustandsübergänge erlaubt sind, bestimmt die Route des Auftragstyps
## (`OrderTypeData.get_route`) – digital oder analog (Abdruck). So entstehen
## weitere Auftragstypen mit anderen Abläufen, ohne diese Klasse zu ändern.

## Bearbeitungszustände. NONE = Auftrag angenommen, aber noch keine Daten/kein Werkstück.
## Die Zahlenwerte stehen in .tres-Dateien und Spielständen: neue Zustände
## immer hinten anhängen.
enum State {
	NONE,
	SCAN,
	DESIGN,
	MILLED,
	FINISHED_GREEN,
	SINTERED,
	GLAZED,
	SHIPPED,
	## Abformung aus der Praxis (analoger Weg)
	IMPRESSION,
	## Mit Gips ausgegossen und abgebunden
	CAST,
	## Sägemodell mit herausnehmbaren Stümpfen
	DIE_MODEL,
	## Aus dem 3D-Drucker (noch mit Harzresten und Stützen)
	PRINTED,
	## Gewaschen und nachbelichtet
	CURED,
	## Ausgearbeitet und poliert
	POLISHED,
	## Abformung desinfiziert, bereit zum Ausgießen
	DISINFECTED,
	## Gipsmodell getrimmt
	TRIMMED,
	## Sockelplatte passend zur Abformung gebohrt und gepinnt, bereit zum Ausgießen
	PINNED,
}

const QUALITY_MIN: int = 0
const QUALITY_MAX: int = 100

var order_id: int = 0
var order_type: OrderTypeData
## Kam als Abdruck statt als Intraoralscan (analoge Route).
var is_analog: bool = false
var state: State = State.NONE
var quality: int = QUALITY_MAX
## Gewählter Rohling (erst ab dem Fräsen gesetzt).
var material: MaterialData


func _init(p_order_id: int = 0, p_order_type: OrderTypeData = null) -> void:
	order_id = p_order_id
	order_type = p_order_type


## Alle Arbeitsschritte dieses Werkstücks in Reihenfolge.
func get_route() -> Array[StationData]:
	if order_type == null:
		return []
	return order_type.get_route(is_analog)


## Nächster Arbeitsschritt (oder null, wenn keiner mehr kommt).
func get_current_step() -> StationData:
	for step: StationData in get_route():
		if step.input_state == state:
			return step
	return null


## Arbeitsschritt, der den aktuellen Zustand erzeugt hat (oder null).
func get_previous_step() -> StationData:
	for step: StationData in get_route():
		if step.output_state == state:
			return step
	return null


## Liefert den Zustand, den der nächste Arbeitsschritt erzeugt (oder -1, wenn es keinen gibt).
func get_next_state() -> int:
	var step: StationData = get_current_step()
	return step.output_state if step != null else -1


func can_advance_to(new_state: State) -> bool:
	return get_next_state() == new_state


## Wechselt in den nächsten Zustand. Gibt false zurück, wenn der Übergang
## laut Auftragstyp nicht erlaubt ist.
func advance_to(new_state: State) -> bool:
	if not can_advance_to(new_state):
		return false
	state = new_state
	return true


## Nach einem Spiel-Update kann sich die Route geändert haben (z. B. neuer
## Zwischenschritt). Liegt das Werkstück unfertig an einer Station, deren Schritt
## einen anderen Eingangszustand erwartet, wird es auf diesen Eingang gesetzt.
func adapt_to_station(station_id: StringName) -> void:
	var current: StationData = get_current_step()
	if current != null and current.id == station_id:
		return
	for step: StationData in get_route():
		if step.id == station_id:
			state = step.input_state
			return


func reduce_quality(amount: int) -> void:
	quality = clampi(quality - amount, QUALITY_MIN, QUALITY_MAX)


func is_shipped() -> bool:
	return state == State.SHIPPED


## Übersetzungsschlüssel für einen Zustand, z. B. „STATE_MILLED“.
static func get_state_key(s: State) -> String:
	return "STATE_" + String(State.keys()[s])

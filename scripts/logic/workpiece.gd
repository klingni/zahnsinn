class_name Workpiece
extends RefCounted
## Ein Werkstück (Auftragskiste) mit Auftrags-ID, Bearbeitungszustand und Qualität.
##
## Welche Zustandsübergänge erlaubt sind, bestimmt der Auftragstyp
## (`OrderTypeData`) – so können später weitere Auftragstypen mit anderen
## Abläufen entstehen, ohne diese Klasse zu ändern.

## Bearbeitungszustände. NONE = Auftrag angenommen, aber noch keine Daten/kein Werkstück.
enum State {
	NONE,
	SCAN,
	DESIGN,
	MILLED,
	FINISHED_GREEN,
	SINTERED,
	GLAZED,
	SHIPPED,
}

const QUALITY_MIN: int = 0
const QUALITY_MAX: int = 100

var order_id: int = 0
var order_type: OrderTypeData
var state: State = State.NONE
var quality: int = QUALITY_MAX
## Gewählter Rohling (erst ab dem Fräsen gesetzt).
var material: MaterialData


func _init(p_order_id: int = 0, p_order_type: OrderTypeData = null) -> void:
	order_id = p_order_id
	order_type = p_order_type


## Liefert den Zustand, den der nächste Arbeitsschritt erzeugt (oder -1, wenn es keinen gibt).
func get_next_state() -> int:
	if order_type == null:
		return -1
	return order_type.get_next_state(state)


func can_advance_to(new_state: State) -> bool:
	return get_next_state() == new_state


## Wechselt in den nächsten Zustand. Gibt false zurück, wenn der Übergang
## laut Auftragstyp nicht erlaubt ist.
func advance_to(new_state: State) -> bool:
	if not can_advance_to(new_state):
		return false
	state = new_state
	return true


func reduce_quality(amount: int) -> void:
	quality = clampi(quality - amount, QUALITY_MIN, QUALITY_MAX)


func is_shipped() -> bool:
	return state == State.SHIPPED


## Übersetzungsschlüssel für einen Zustand, z. B. „STATE_MILLED“.
static func get_state_key(s: State) -> String:
	return "STATE_" + String(State.keys()[s])

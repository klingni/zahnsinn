class_name TutorialProgress
extends RefCounted
## Fortschritt der Anleitung – reine Logik ohne Szene.
##
## Ein Schritt gilt als erledigt, sobald der Anleitungs-Auftrag auf seinem
## Arbeitsablauf mindestens den Zielzustand erreicht hat. So bleibt die
## Anleitung stimmig, auch wenn der Spieler vorarbeitet oder ein Tag endet.

## Kein Anleitungsschritt mehr offen.
const FINISHED: int = -1

var tutorial: TutorialData
var step_index: int = 0


func _init(p_tutorial: TutorialData, p_step_index: int = 0) -> void:
	tutorial = p_tutorial
	step_index = p_step_index if p_step_index < tutorial.steps.size() else FINISHED


func is_finished() -> bool:
	return step_index == FINISHED


func get_current_step() -> TutorialStepData:
	return null if is_finished() else tutorial.steps[step_index]


## Mit dem aktuellen Zustand des Auftrags weiterschalten. Gibt zurück, ob sich
## der Schritt geändert hat.
func update(order_state: Workpiece.State) -> bool:
	var route: Array[StationData] = tutorial.order_type.get_route(false)
	var reached: int = _route_position(route, order_state)
	var changed: bool = false
	while not is_finished():
		var step: TutorialStepData = get_current_step()
		if step.wait_for_day_end or _route_position(route, step.goal_state) > reached:
			break
		_advance()
		changed = true
	return changed


## Feierabend: Ein Schritt, der darauf wartet, ist erledigt.
func on_day_ended() -> bool:
	var step: TutorialStepData = get_current_step()
	if step == null or not step.wait_for_day_end:
		return false
	_advance()
	return true


func _advance() -> void:
	step_index += 1
	if step_index >= tutorial.steps.size():
		step_index = FINISHED


## Position eines Zustands auf dem Ablauf: 0 = angenommen, n = nach Schritt n.
static func _route_position(route: Array[StationData], state: Workpiece.State) -> int:
	if state == Workpiece.State.NONE:
		return 0
	for i: int in route.size():
		if route[i].output_state == state:
			return i + 1
	return 0

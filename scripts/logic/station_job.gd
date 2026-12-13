class_name StationJob
extends RefCounted
## Ein Werkstück, das gerade an einer Station bearbeitet wird.

var workpiece: Workpiece
var manual_minutes_done: float = 0.0
var machine_minutes_done: float = 0.0
var finished: bool = false
## ID des Mitarbeiters, der dieses Werkstück abholen will (0 = niemand).
var reserved_by: int = 0

## Arbeitsschritt dieses Werkstücks an der Station (mit angewendeten Ausbauten).
var step: StationData


func _init(p_workpiece: Workpiece, p_step: StationData) -> void:
	workpiece = p_workpiece
	step = p_step


## Schrittwerte austauschen (z. B. nach einem Ausbau). Der bisherige
## Fortschritt in Minuten bleibt erhalten.
func set_step(p_step: StationData) -> void:
	step = p_step
	if not finished and manual_minutes_done >= step.manual_minutes and machine_minutes_done >= step.machine_minutes:
		finished = true


func is_in_manual_phase() -> bool:
	return not finished and manual_minutes_done < step.manual_minutes


## Fortschritt 0.0–1.0 über beide Phasen.
func get_progress() -> float:
	if finished:
		return 1.0
	var total: float = step.get_total_minutes()
	if total <= 0.0:
		return 1.0
	return clampf((manual_minutes_done + machine_minutes_done) / total, 0.0, 1.0)


## Verbraucht bis zu `minutes` Spielminuten. Gibt die übrig gebliebenen Minuten zurück.
## Die Handarbeits-Phase läuft nur mit Bediener; `operator_speed` ist dessen
## Arbeitstempo (1.0 = Spieler, 0.0 = niemand da).
func advance(minutes: float, operator_speed: float = 0.0) -> float:
	var remaining: float = minutes
	if is_in_manual_phase():
		if operator_speed <= 0.0:
			return remaining
		var work_needed: float = step.manual_minutes - manual_minutes_done
		var work_possible: float = remaining * operator_speed
		if work_possible < work_needed:
			manual_minutes_done += work_possible
			return 0.0
		manual_minutes_done = step.manual_minutes
		remaining -= work_needed / operator_speed
	var machine_step: float = minf(remaining, step.machine_minutes - machine_minutes_done)
	machine_minutes_done += machine_step
	remaining -= machine_step
	if machine_minutes_done >= step.machine_minutes:
		finished = true
	return remaining

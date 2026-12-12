class_name Station
extends StaticBody3D
## Basis aller Stationen.
##
## Prüft den Eingangszustand, lässt die Bearbeitung in Spielzeit laufen
## (Handarbeit nur mit Bediener in der `OperatorZone`, Maschinenzeit
## selbstständig) und zeigt den Fortschritt über einer 3D-Anzeige an.
##
## Erweiterungspunkte für spezielle Stationen (später auch Minispiele):
## `_begin_insert`, `_interact_empty_handed`, `_get_empty_hand_prompt`,
## `_on_job_finished`.

const WORKPIECE_VISUAL_SCENE: PackedScene = preload("res://scenes/items/workpiece_visual.tscn")
const GROUP: StringName = &"stations"
const MINUTES_PER_HOUR: float = 60.0

## Grundwerte der Station. Zur Laufzeit gelten die Werte in `processor.data`
## (mit angewendeten Ausbauten).
@export var data: StationData
## Station erscheint erst, wenn dieser Ausbau gekauft wurde (leer = immer da).
@export var required_upgrade: UpgradeData
## Abstand der Werkstück-Plätze entlang der lokalen X-Achse des `SlotAnchor`.
@export var slot_spacing: float = 0.28

var processor: StationProcessor
var _operator_present: bool = false
var _slot_visuals: Array[WorkpieceVisual] = []
var _base_collision_layer: int = 0

@onready var _interactable: Interactable = $Interactable
@onready var _display: ProgressDisplay3D = $Display
@onready var _slot_anchor: Node3D = $SlotAnchor
@onready var _operator_zone: Area3D = $OperatorZone


func _ready() -> void:
	assert(data != null, "Station %s hat keine StationData" % name)
	add_to_group(GROUP)
	_base_collision_layer = collision_layer
	processor = StationProcessor.new(data)
	processor.job_finished.connect(_on_job_finished)
	_interactable.display_name = data.display_name
	_interactable.info_text = data.info_text
	_interactable.prompt_provider = get_prompt
	_interactable.interaction_handler = interact
	_operator_zone.body_entered.connect(_on_operator_zone_body_entered)
	_operator_zone.body_exited.connect(_on_operator_zone_body_exited)
	EventBus.time_advanced.connect(_on_time_advanced)
	EventBus.upgrades_changed.connect(_apply_upgrades)
	_rebuild_slots()
	_apply_upgrades()


func is_available() -> bool:
	return required_upgrade == null or GameState.has_upgrade(required_upgrade.id)


## Werte der gekauften Ausbauten übernehmen und die Station ein-/ausblenden.
func _apply_upgrades() -> void:
	var available: bool = is_available()
	visible = available
	collision_layer = _base_collision_layer if available else 0
	_operator_zone.monitoring = available
	var effective: StationData = UpgradeRules.apply_to_station(data, GameState.get_owned_upgrades())
	var capacity_changed: bool = effective.capacity != processor.data.capacity
	processor.set_data(effective)
	if capacity_changed:
		_rebuild_slots()
	_refresh()


func get_prompt(player: Player) -> String:
	var held: Workpiece = player.held
	if held != null:
		if processor.is_valid_input(held):
			if processor.has_free_slot():
				return tr("PROMPT_ACTION") % tr(data.insert_action)
			return tr("STATUS_FULL")
		if processor.has_finished_job():
			return tr("STATUS_HANDS_FULL")
		return tr("STATUS_WRONG_STEP") % [held.order_id, tr(Workpiece.get_state_key(held.state))]
	var finished: StationJob = _get_first_finished_job()
	if finished != null:
		return tr("PROMPT_TAKE") % finished.workpiece.order_id
	return _get_empty_hand_prompt()


func interact(player: Player) -> void:
	if player.is_holding():
		if processor.can_accept(player.held):
			_begin_insert(player)
	elif processor.has_finished_job():
		player.hold(processor.take_finished())
		_refresh()
	else:
		_interact_empty_handed(player)


## Legt ein Werkstück ein und aktualisiert die Anzeige.
func insert_workpiece(workpiece: Workpiece) -> bool:
	if processor.insert(workpiece) == null:
		return false
	_refresh()
	return true


## Wird aufgerufen, wenn der Spieler ein passendes Werkstück einlegen möchte.
## Standard: sofort einlegen. Spezielle Stationen können z. B. erst ein Menü zeigen.
func _begin_insert(player: Player) -> void:
	insert_workpiece(player.take_held())


## Interaktion mit leeren Händen, wenn nichts zum Entnehmen bereitliegt.
func _interact_empty_handed(_player: Player) -> void:
	pass


func _get_empty_hand_prompt() -> String:
	if processor.jobs.is_empty():
		return tr("STATUS_IDLE")
	return tr("STATUS_WORKING")


## Wird aufgerufen, sobald ein Werkstück fertig ist (Ausgangszustand bereits gesetzt).
func _on_job_finished(job: StationJob) -> void:
	EventBus.workpiece_state_changed.emit(job.workpiece)
	_refresh()


func _get_first_finished_job() -> StationJob:
	for job: StationJob in processor.jobs:
		if job.finished:
			return job
	return null


func _on_time_advanced(minutes: float) -> void:
	if processor.jobs.is_empty():
		return
	var machine_minutes: float = processor.advance(minutes, 1.0 if _operator_present else 0.0)
	if machine_minutes > 0.0 and processor.data.power_cost_per_hour > 0.0:
		EventBus.power_consumed.emit(machine_minutes / MINUTES_PER_HOUR * processor.data.power_cost_per_hour)
	_refresh_display()


func _on_operator_zone_body_entered(body: Node3D) -> void:
	if body is Player:
		_operator_present = true


func _on_operator_zone_body_exited(body: Node3D) -> void:
	if body is Player:
		_operator_present = false


## Plätze (Werkstück-Modelle und Fortschrittsbalken) passend zur Kapazität anlegen.
func _rebuild_slots() -> void:
	for visual: WorkpieceVisual in _slot_visuals:
		visual.queue_free()
	_slot_visuals.clear()
	var capacity: int = processor.data.capacity
	var offset: float = -slot_spacing * (capacity - 1) * 0.5
	for i: int in capacity:
		var visual: WorkpieceVisual = WORKPIECE_VISUAL_SCENE.instantiate() as WorkpieceVisual
		visual.position = Vector3(offset + slot_spacing * i, 0.0, 0.0)
		visual.visible = false
		_slot_anchor.add_child(visual)
		_slot_visuals.append(visual)
	_display.setup(tr(data.display_name), capacity)


func _refresh() -> void:
	for i: int in _slot_visuals.size():
		var visual: WorkpieceVisual = _slot_visuals[i]
		if i < processor.jobs.size():
			visual.visible = true
			visual.show_workpiece(processor.jobs[i].workpiece)
		else:
			visual.visible = false
	_refresh_display()


func _refresh_display() -> void:
	for i: int in processor.data.capacity:
		if i >= processor.jobs.size():
			_display.set_slot(i, ProgressDisplay3D.SlotState.EMPTY, 0.0, "")
			continue
		var job: StationJob = processor.jobs[i]
		var order_id: int = job.workpiece.order_id
		if job.finished:
			_display.set_slot(i, ProgressDisplay3D.SlotState.DONE, 1.0, tr("SLOT_DONE") % order_id)
		elif job.is_in_manual_phase() and not _operator_present:
			_display.set_slot(
				i, ProgressDisplay3D.SlotState.WAITING_FOR_OPERATOR, job.get_progress(),
				tr("SLOT_WAITING") % order_id
			)
		else:
			_display.set_slot(
				i, ProgressDisplay3D.SlotState.WORKING, job.get_progress(),
				tr("SLOT_LINE") % [order_id, roundi(job.get_progress() * 100.0)]
			)


# --- Speichern ---

func get_save_data() -> Dictionary:
	var jobs: Array[Dictionary] = []
	for job: StationJob in processor.jobs:
		jobs.append({
			"workpiece": SaveCodec.workpiece_to_dict(job.workpiece),
			"manual_done": job.manual_minutes_done,
			"machine_done": job.machine_minutes_done,
			"finished": job.finished,
		})
	return {"jobs": jobs}


func load_save_data(save_data: Dictionary, content: ContentData) -> void:
	processor.jobs.clear()
	for entry: Variant in save_data.get("jobs", []) as Array:
		if not entry is Dictionary or processor.jobs.size() >= processor.data.capacity:
			continue
		var job_data: Dictionary = entry as Dictionary
		var workpiece: Workpiece = SaveCodec.workpiece_from_dict(job_data.get("workpiece", {}) as Dictionary, content)
		if workpiece == null:
			continue
		processor.restore_job(
			workpiece,
			float(job_data.get("manual_done", 0.0)),
			float(job_data.get("machine_done", 0.0)),
			bool(job_data.get("finished", false))
		)
	_refresh()

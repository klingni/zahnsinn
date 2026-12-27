class_name Station
extends StaticBody3D
## Basis aller Stationen.
##
## Prüft den Eingangszustand, lässt die Bearbeitung in Spielzeit laufen
## (Handarbeit nur mit Bediener in der `OperatorZone`, Maschinenzeit
## selbstständig) und zeigt den Fortschritt über einer 3D-Anzeige an.
##
## Bediener sind der Spieler (in der `OperatorZone`) oder Mitarbeiter, die
## sich mit `begin_staff_work` anmelden. Für die Mitarbeiter-Planung stellt
## jede Station ein `WorkSite` bereit.
##
## Erweiterungspunkte für spezielle Stationen (später auch Minispiele):
## `_begin_insert`, `_interact_empty_handed`, `_get_empty_hand_prompt`,
## `_on_job_finished`, `insert_by_staff`, `_get_site_kind`.

const WORKPIECE_VISUAL_SCENE: PackedScene = preload("res://scenes/items/workpiece_visual.tscn")
const GROUP: StringName = &"stations"
const MINUTES_PER_HOUR: float = 60.0
## Arbeitstempo des Spielers.
const PLAYER_WORK_SPEED: float = 1.0
## Ergebnis-Markierung „Minispiele abgeschaltet“ (echte Ergebnisse liegen in 0–1).
const NO_MINIGAME: float = -2.0

## Grundwerte der Station. Zur Laufzeit gelten die Werte in `processor.data`
## (mit angewendeten Ausbauten).
@export var data: StationData
## Station erscheint erst, wenn dieser Ausbau gekauft wurde (leer = immer da).
@export var required_upgrade: UpgradeData
## Abstand der Werkstück-Plätze entlang der lokalen X-Achse des `SlotAnchor`.
@export var slot_spacing: float = 0.28
## Werkzeuge auf dem Tisch, die beim Arbeiten in 3D durch bewegliche ersetzt werden.
@export var bench_tools: Node3D

var processor: StationProcessor
var work_site: WorkSite
var _player_present: bool = false
## Angemeldete Mitarbeiter: ID → [Arbeitstempo, Qualitätsabzug pro Handwerksschritt].
var _staff_workers: Dictionary[int, Vector2] = {}
var _slot_visuals: Array[WorkpieceVisual] = []
var _base_collision_layer: int = 0
var _sound: StationSound

@onready var _interactable: Interactable = $Interactable
@onready var _display: ProgressDisplay3D = $Display
@onready var _slot_anchor: Node3D = $SlotAnchor
@onready var _operator_zone: Area3D = $OperatorZone
@onready var _operator_spot: Node3D = $OperatorZone/Shape


func _ready() -> void:
	assert(data != null, "Station %s hat keine StationData" % name)
	add_to_group(GROUP)
	_base_collision_layer = collision_layer
	processor = StationProcessor.new(data)
	processor.job_finished.connect(_on_job_finished)
	processor.manual_phase_completed.connect(_on_manual_phase_completed)
	work_site = WorkSite.new(processor, _get_site_kind())
	work_site.host = self
	_interactable.display_name = data.display_name
	_interactable.info_text = data.info_text
	_interactable.prompt_provider = get_prompt
	_interactable.interaction_handler = interact
	_operator_zone.body_entered.connect(_on_operator_zone_body_entered)
	_operator_zone.body_exited.connect(_on_operator_zone_body_exited)
	EventBus.time_advanced.connect(_on_time_advanced)
	EventBus.upgrades_changed.connect(_apply_upgrades)
	EventBus.power_changed.connect(_on_power_changed)
	_sound = StationSound.new()
	_sound.position = Vector3(0.0, 1.0, 0.0)
	add_child(_sound)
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
	work_site.available = available
	work_site.position = get_operator_position()
	var old_capacity: int = processor.data.capacity
	processor.apply_upgrades(data, GameState.get_owned_upgrades())
	if processor.data.capacity != old_capacity:
		_rebuild_slots()
	_refresh()


func get_prompt(player: Player) -> String:
	var held: Workpiece = player.held
	if held != null:
		var step: StationData = processor.get_step_for(held)
		if step != null:
			if processor.has_free_slot():
				return tr("PROMPT_ACTION") % tr(step.insert_action)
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
	return _insert_job(workpiece) != null


func _insert_job(workpiece: Workpiece) -> StationJob:
	var job: StationJob = processor.insert(workpiece)
	if job == null:
		return null
	_charge_materials(job.step)
	_refresh()
	return job


func _charge_materials(step: StationData) -> void:
	for material: MaterialData in step.consumed_materials:
		EventBus.material_used.emit(material)


## Standpunkt des Bedieners vor der Station (auf dem Boden).
func get_operator_position() -> Vector3:
	var spot: Vector3 = _operator_spot.global_position
	return Vector3(spot.x, 0.0, spot.z)


# --- Mitarbeiter ---

## Art der Station für die Mitarbeiter-Planung.
func _get_site_kind() -> WorkSite.Kind:
	return WorkSite.Kind.PROCESS


## Ein Mitarbeiter legt ein Werkstück ein. Gibt false zurück, wenn es nicht geht.
func insert_by_staff(workpiece: Workpiece) -> bool:
	return insert_workpiece(workpiece)


## Ein Mitarbeiter entnimmt ein bestimmtes fertiges Werkstück (oder null).
func take_job_for_staff(job: StationJob) -> Workpiece:
	var workpiece: Workpiece = processor.take_job(job)
	if workpiece != null:
		job.reserved_by = 0
		_refresh()
	return workpiece


## Mitarbeiter beginnt an dieser Station zu arbeiten.
func begin_staff_work(worker_id: int, work_speed: float, quality_penalty: int) -> void:
	_staff_workers[worker_id] = Vector2(work_speed, quality_penalty)
	_refresh_display()


func end_staff_work(worker_id: int) -> void:
	_staff_workers.erase(worker_id)
	_refresh_display()


## Tempo, mit dem gerade Handarbeit geleistet wird (0 = niemand da).
func get_operator_speed() -> float:
	var speed: float = PLAYER_WORK_SPEED if _player_present else 0.0
	for worker: Vector2 in _staff_workers.values():
		speed = maxf(speed, worker.x)
	return speed


func has_operator() -> bool:
	return get_operator_speed() > 0.0


## Handwerkliche Schritte von Mitarbeitern kosten je nach Qualifikation Qualität.
## Arbeitet der Spieler mit, zählt seine Arbeit.
func _on_manual_phase_completed(job: StationJob) -> void:
	if not job.step.is_craft_step or _player_present or _staff_workers.is_empty():
		return
	var penalty: int = 0
	var best_speed: float = 0.0
	for worker: Vector2 in _staff_workers.values():
		if worker.x > best_speed:
			best_speed = worker.x
			penalty = int(worker.y)
	job.workpiece.reduce_quality(penalty)


## Wird aufgerufen, wenn der Spieler ein passendes Werkstück einlegen möchte.
## Standard: sofort einlegen – oder erst das Minispiel des Schritts spielen.
## Spezielle Stationen können z. B. erst ein Menü zeigen.
func _begin_insert(player: Player) -> void:
	var workpiece: Workpiece = player.held
	var step: StationData = processor.get_step_for(workpiece)
	if step != null and step.minigame != null:
		var context: Dictionary = {}
		_play_minigame(step.minigame, context, func(score: float) -> void:
			if not _can_still_insert(player, workpiece):
				return
			if bool(context.get(Minigame.CONTEXT_FAILED, false)):
				_on_step_failed(step, context)
				return
			player.take_held()
			_apply_minigame_result(_insert_job(workpiece), step.minigame, score)
		)
		return
	insert_workpiece(player.take_held())


# --- Minispiele ---

## Startet ein Minispiel; `on_score` bekommt das Ergebnis 0–1. Sind Minispiele
## abgeschaltet, kommt sofort `NO_MINIGAME` (mittleres Ergebnis, Handarbeit
## bleibt nötig). Bricht der Spieler ab, passiert nichts – außer bei
## `cancel_as_default`, dann gilt der Abbruch wie „abgeschaltet“.
## Minispiele können Zusatzergebnisse in `context` ablegen (z. B. die gewählte Farbe).
func _play_minigame(
	minigame: MinigameData, context: Dictionary, on_score: Callable, cancel_as_default: bool = false
) -> void:
	if not GameState.minigames_enabled:
		on_score.call(NO_MINIGAME)
		return
	context[Minigame.CONTEXT_STATION] = self
	EventBus.minigame_requested.emit(minigame, context, func(score: float) -> void:
		if score >= 0.0:
			on_score.call(score)
		elif cancel_as_default:
			on_score.call(NO_MINIGAME)
	)


## Der Spieler arbeitet in 3D an dieser Station: Tisch für die Werkzeuge frei machen.
func set_bench_mode(is_active: bool) -> void:
	_slot_anchor.visible = not is_active
	if bench_tools != null:
		bench_tools.visible = not is_active


## Darf das Werkstück nach Menü oder Minispiel noch eingelegt werden?
## (Der Spieler könnte inzwischen etwas anderes halten oder die Station voll sein.)
func _can_still_insert(player: Player, workpiece: Workpiece) -> bool:
	return player.held == workpiece and processor.can_accept(workpiece)


## Ergebnis eines Minispiels anwenden: Qualitätsabzug, und die Handarbeit ist
## damit erledigt. Ohne Minispiel (`NO_MINIGAME`) gilt das mittlere Ergebnis und
## der Spieler arbeitet wie gewohnt an der Station.
func _apply_minigame_result(job: StationJob, minigame: MinigameData, score: float) -> void:
	if job == null:
		return
	var played: bool = score != NO_MINIGAME
	var effective_score: float = score if played else minigame.default_score
	var penalty: int = MinigameRules.get_penalty(effective_score, minigame.max_quality_penalty)
	job.workpiece.reduce_quality(penalty)
	if played:
		job.manual_minutes_done = job.step.manual_minutes
		EventBus.notification_posted.emit(
			tr("MSG_MINIGAME_RESULT") % [tr(minigame.title), roundi(score * 100.0), penalty]
		)
	_refresh()


## Minispiel misslungen (z. B. Blase im Stumpf): Material ist verbraucht, das
## Werkstück bleibt in der Hand und der Schritt muss wiederholt werden.
func _on_step_failed(step: StationData, context: Dictionary) -> void:
	_charge_materials(step)
	var message: String = str(context.get(Minigame.CONTEXT_FAILED_MESSAGE, "MSG_STEP_FAILED"))
	EventBus.notification_posted.emit(tr(message))
	EventBus.sound_requested.emit(&"complaint")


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
	_sound.play_finish(data.finish_sound)
	_refresh()


func _get_first_finished_job() -> StationJob:
	for job: StationJob in processor.jobs:
		if job.finished:
			return job
	return null


## Läuft die Station gerade? Bei Stromausfall stehen Geräte mit Strombedarf still.
func is_powered() -> bool:
	return GameState.power_on or not processor.data.needs_power


func _on_power_changed(_is_on: bool) -> void:
	_refresh_display()


func _on_time_advanced(minutes: float) -> void:
	if processor.jobs.is_empty() or not is_powered():
		return
	var operator_speed: float = get_operator_speed()
	var manual_running: bool = operator_speed > 0.0 and processor.is_manual_work_ready()
	var machine_minutes: float = processor.advance(minutes, operator_speed)
	if machine_minutes > 0.0:
		_sound.pulse(data.machine_sound)
	elif manual_running:
		_sound.pulse(data.manual_sound)
	if machine_minutes > 0.0 and processor.data.power_cost_per_hour > 0.0:
		EventBus.power_consumed.emit(machine_minutes / MINUTES_PER_HOUR * processor.data.power_cost_per_hour)
	_refresh_display()


func _on_operator_zone_body_entered(body: Node3D) -> void:
	if body is Player:
		_player_present = true


func _on_operator_zone_body_exited(body: Node3D) -> void:
	if body is Player:
		_player_present = false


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
		elif not is_powered():
			_display.set_slot(
				i, ProgressDisplay3D.SlotState.WAITING_FOR_OPERATOR, job.get_progress(),
				tr("SLOT_NO_POWER") % order_id
			)
		elif job.is_in_manual_phase() and not has_operator():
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
		if not bool(job_data.get("finished", false)):
			workpiece.adapt_to_station(data.id)
		processor.restore_job(
			workpiece,
			float(job_data.get("manual_done", 0.0)),
			float(job_data.get("machine_done", 0.0)),
			bool(job_data.get("finished", false))
		)
	_refresh()

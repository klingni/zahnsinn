class_name StaffCoordinator
extends Node3D
## Bringt die angestellten Mitarbeiter (`GameState.staff`) als Figuren ins
## Labor und versorgt sie mit einer gemeinsamen `StaffPlanner`-Sicht auf
## die Stationen.

const GROUP: StringName = &"staff_coordinator"
const WORKER_SCENE: PackedScene = preload("res://scenes/staff/worker.tscn")
## Abstand zwischen neu eintretenden Mitarbeitern.
const SPAWN_SPACING: float = 0.7

## Hier betreten neue Mitarbeiter das Labor.
@export var spawn_point: Node3D
## Wird gebraucht, um Arbeitskisten entlassener Mitarbeiter abzulegen.
@export var player: Player

var planner: StaffPlanner
var _workers: Dictionary[int, Worker] = {}


func _ready() -> void:
	add_to_group(GROUP)
	planner = StaffPlanner.new(OrderManager.get_order, OrderManager.has_waiting_order)
	EventBus.staff_changed.connect(_sync_workers)
	# Stationen sind erst nach ihrem eigenen _ready vollständig.
	_collect_sites.call_deferred()
	_sync_workers()


func get_workers() -> Array[Worker]:
	var result: Array[Worker] = []
	for worker: Worker in _workers.values():
		result.append(worker)
	return result


func get_worker(member_id: int) -> Worker:
	return _workers.get(member_id)


func _collect_sites() -> void:
	planner.sites.clear()
	for node: Node in get_tree().get_nodes_in_group(Station.GROUP):
		planner.sites.append((node as Station).work_site)


## Figuren für neue Mitarbeiter anlegen, entlassene entfernen.
func _sync_workers() -> void:
	var employed: Dictionary[int, StaffMember] = {}
	for member: StaffMember in GameState.staff:
		employed[member.id] = member
	for member_id: int in _workers.keys():
		if not employed.has(member_id):
			_remove_worker(member_id)
	var index: int = 0
	for member: StaffMember in GameState.staff:
		if not _workers.has(member.id):
			_spawn_worker(member, index)
		index += 1


func _spawn_worker(member: StaffMember, index: int) -> void:
	var worker: Worker = WORKER_SCENE.instantiate() as Worker
	worker.setup(member, planner)
	add_child(worker)
	if spawn_point != null:
		worker.global_position = spawn_point.global_position + Vector3(SPAWN_SPACING * index, 0.0, 0.0)
	_workers[member.id] = worker


func _remove_worker(member_id: int) -> void:
	var worker: Worker = _workers[member_id]
	_workers.erase(member_id)
	if worker.held != null and player != null:
		player.spawn_dropped_workpiece(worker.take_held(), worker.global_position, worker.rotation.y)
	worker.queue_free()


# --- Speichern ---

func get_save_data() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for worker: Worker in _workers.values():
		result.append(worker.get_save_data())
	return result


func load_save_data(entries: Array, content: ContentData) -> void:
	for entry: Variant in entries:
		if not entry is Dictionary:
			continue
		var worker: Worker = _workers.get(int((entry as Dictionary).get("id", 0)))
		if worker != null:
			worker.load_save_data(entry as Dictionary, content)

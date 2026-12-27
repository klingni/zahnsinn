class_name Worker
extends Node3D
## Ein Mitarbeiter als runde Figur (`PersonFigure`): plant mit `StaffPlanner` die nächste
## Aufgabe, läuft über das Navigationsnetz zur Station, trägt eine
## Arbeitskiste und leistet dort Handarbeit.

enum Phase { IDLE, WALKING, OPERATING }

## Gehtempo in Metern pro Spielminute (wird mit dem Zeitfaktor skaliert).
const WALK_SPEED: float = 1.6
## Bis auf diesen Abstand gilt ein Wegpunkt als erreicht.
const ARRIVE_DISTANCE: float = 0.15
## So oft (echte Sekunden) wird neu geplant, wenn es nichts zu tun gibt.
const REPLAN_INTERVAL: float = 0.5
const TURN_SPEED: float = 10.0

var member: StaffMember
var held: Workpiece
var planner: StaffPlanner
## Nur für Tests: Wege sofort zurücklegen.
var instant_travel: bool = false

var _phase: Phase = Phase.IDLE
var _task: StaffTask
var _path: PackedVector3Array = PackedVector3Array()
var _path_index: int = 0
var _replan_cooldown: float = 0.0
var _operating_station: Station

@onready var _figure: PersonFigure = $Figure
@onready var _name_label: Label3D = $NameLabel
@onready var _carry: WorkpieceVisual = $CarryAnchor/WorkpieceVisual


func setup(p_member: StaffMember, p_planner: StaffPlanner) -> void:
	member = p_member
	planner = p_planner


func _ready() -> void:
	_figure.build(PersonFigure.Outfit.TECHNICIAN, member.employee_type.color, member.display_name)
	_name_label.text = tr("STAFF_LABEL") % [member.display_name, tr(member.employee_type.display_name)]
	_update_carry()


func _exit_tree() -> void:
	_release_all()


func get_phase() -> Phase:
	return _phase


func get_task() -> StaffTask:
	return _task


func hold(workpiece: Workpiece) -> void:
	held = workpiece
	_update_carry()


func take_held() -> Workpiece:
	var workpiece: Workpiece = held
	held = null
	_update_carry()
	return workpiece


func _process(_delta: float) -> void:
	var is_active: bool = TimeManager.clock.running
	_figure.is_walking = is_active and _phase == Phase.WALKING
	_figure.is_working = is_active and _phase == Phase.OPERATING
	_figure.is_carrying = held != null


func _physics_process(delta: float) -> void:
	if planner == null or not TimeManager.clock.running:
		return
	match _phase:
		Phase.IDLE:
			_replan_cooldown -= delta
			if _replan_cooldown <= 0.0:
				_plan()
		Phase.WALKING:
			_follow_path(delta)
		Phase.OPERATING:
			if _operating_station == null or not _operating_station.processor.is_manual_work_ready():
				_stop_operating()


# --- Planung ---

func _plan() -> void:
	planner.available_materials = GameState.get_available_materials()
	_task = planner.plan(member.id, member.employee_type, held, global_position)
	match _task.kind:
		StaffTask.Kind.WAIT:
			_replan_cooldown = REPLAN_INTERVAL
			return
		StaffTask.Kind.PICK_UP:
			_task.job.reserved_by = member.id
		StaffTask.Kind.DELIVER:
			if _task.site.processor.needs_operator_for(held):
				_task.site.reserved_by = member.id
		StaffTask.Kind.OPERATE, StaffTask.Kind.ACCEPT_ORDER:
			_task.site.reserved_by = member.id
	_walk_to(_task.site.position)


func _on_arrived() -> void:
	var station: Station = _task.site.host as Station
	if station == null:
		_finish_task()
		return
	match _task.kind:
		StaffTask.Kind.PICK_UP:
			var workpiece: Workpiece = station.take_job_for_staff(_task.job)
			if workpiece != null:
				hold(workpiece)
		StaffTask.Kind.DELIVER:
			if held != null and station.insert_by_staff(held):
				take_held()
				if _can_operate(station):
					_start_operating(station)
					return
		StaffTask.Kind.OPERATE:
			if _can_operate(station):
				_start_operating(station)
				return
		StaffTask.Kind.ACCEPT_ORDER:
			if station is IntakeStation and (station as IntakeStation).accept_order():
				if _can_operate(station):
					_start_operating(station)
					return
	_finish_task()


func _can_operate(station: Station) -> bool:
	return (
		station.processor.is_manual_work_ready()
		and member.employee_type.can_work_at(station.processor.data.id)
	)


func _start_operating(station: Station) -> void:
	_operating_station = station
	_task.site.reserved_by = member.id
	station.begin_staff_work(member.id, member.employee_type.work_speed, member.employee_type.quality_penalty_per_craft_step)
	_face(station.global_position)
	_phase = Phase.OPERATING


func _stop_operating() -> void:
	if _operating_station != null:
		_operating_station.end_staff_work(member.id)
		_operating_station = null
	_finish_task()


func _finish_task() -> void:
	_release_all()
	_task = null
	_phase = Phase.IDLE
	_replan_cooldown = 0.0


## Alle Reservierungen und Anmeldungen dieses Mitarbeiters aufheben.
func _release_all() -> void:
	if _operating_station != null:
		_operating_station.end_staff_work(member.id)
		_operating_station = null
	if _task == null:
		return
	if _task.site != null and _task.site.reserved_by == member.id:
		_task.site.reserved_by = 0
	if _task.job != null and _task.job.reserved_by == member.id:
		_task.job.reserved_by = 0


# --- Bewegung ---

func _walk_to(target: Vector3) -> void:
	_phase = Phase.WALKING
	_path_index = 0
	if instant_travel:
		global_position = target
		_path = PackedVector3Array([target])
		return
	_path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, target, true)
	if _path.is_empty():
		_path = PackedVector3Array([target])
	elif _path[_path.size() - 1].distance_to(target) > ARRIVE_DISTANCE:
		_path.append(target)


func _follow_path(delta: float) -> void:
	var step: float = WALK_SPEED * TimeManager.get_time_scale() * delta
	while _path_index < _path.size():
		var waypoint: Vector3 = Vector3(_path[_path_index].x, global_position.y, _path[_path_index].z)
		var to_waypoint: Vector3 = waypoint - global_position
		var distance: float = to_waypoint.length()
		if distance <= maxf(step, ARRIVE_DISTANCE):
			global_position = waypoint
			step -= distance
			_path_index += 1
			continue
		global_position += to_waypoint / distance * step
		_turn_towards(to_waypoint, delta)
		return
	_on_arrived()


func _turn_towards(direction: Vector3, delta: float) -> void:
	var target_yaw: float = atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, TURN_SPEED * delta))


func _face(point: Vector3) -> void:
	var direction: Vector3 = point - global_position
	if Vector2(direction.x, direction.z).length() > ARRIVE_DISTANCE:
		rotation.y = atan2(-direction.x, -direction.z)


func _update_carry() -> void:
	if _carry == null:
		return
	_carry.visible = held != null
	if held != null:
		_carry.show_workpiece(held)


# --- Speichern ---

func get_save_data() -> Dictionary:
	return {
		"id": member.id,
		"held": SaveCodec.workpiece_to_dict(held) if held != null else null,
		"position": SaveCodec.vector3_to_array(global_position),
	}


func load_save_data(save_data: Dictionary, content: ContentData) -> void:
	global_position = SaveCodec.array_to_vector3(save_data.get("position", []) as Array)
	var held_data: Variant = save_data.get("held")
	if held_data is Dictionary:
		hold(SaveCodec.workpiece_from_dict(held_data as Dictionary, content))

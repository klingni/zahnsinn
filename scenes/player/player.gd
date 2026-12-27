class_name Player
extends CharacterBody3D
## First-Person-Spieler: Bewegung, Maus-Look, Interaktion und ein Werkstück in der Hand.

const DROPPED_WORKPIECE_SCENE: PackedScene = preload("res://scenes/items/dropped_workpiece.tscn")
const STEP_SOUND: AudioStream = preload("res://audio/step.wav")
const STEP_VOLUME_DB: float = -10.0

@export var walk_speed: float = 3.5
@export var acceleration: float = 12.0
@export var mouse_sensitivity: float = 0.0025
@export var max_pitch_degrees: float = 85.0
## Abstand vor dem Spieler, wenn ein Werkstück ohne Ziel abgelegt wird.
@export var drop_distance: float = 0.8
## Kleiner Abstand über der Fläche beim Ablegen, damit nichts im Tisch steckt.
@export var drop_surface_offset: float = 0.005
## Schrittlänge für die Schrittgeräusche.
@export var step_length: float = 0.7
## Zufällige Tonhöhen-Abweichung der Schritte, damit sie nicht mechanisch klingen.
@export var step_pitch_variation: float = 0.12


var held: Workpiece
## Wird von der Hauptszene abgeschaltet, solange ein Menü offen ist.
var input_enabled: bool = false:
	set = set_input_enabled

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _current_interactable: Interactable
var _last_title: String = ""
var _last_prompt: String = ""
var _step_distance: float = 0.0
var _step_player: AudioStreamPlayer

@onready var _head: Node3D = $Head
@onready var _ray: RayCast3D = $Head/Camera/InteractionRay
@onready var _hand: Node3D = $Head/Camera/Hand
@onready var _hand_visual: WorkpieceVisual = $Head/Camera/Hand/WorkpieceVisual


func _ready() -> void:
	_hand_visual.visible = false
	EventBus.bench_work_changed.connect(func(is_active: bool) -> void: _hand.visible = not is_active)
	_step_player = AudioStreamPlayer.new()
	_step_player.stream = STEP_SOUND
	_step_player.bus = &"Effects"
	_step_player.volume_db = STEP_VOLUME_DB
	add_child(_step_player)


func set_input_enabled(value: bool) -> void:
	input_enabled = value
	if not input_enabled:
		_set_prompt("", "", false)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(motion.relative)
		return
	# Auf dem Handy erzeugt jede Berührung auch einen Mausklick – benutzt wird
	# dort nur über den Touch-Knopf.
	if event is InputEventMouseButton and Settings.is_touch_enabled():
		return
	if event.is_action_pressed("interact"):
		if _current_interactable != null:
			_current_interactable.interact(self)
			_update_prompt(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("drop"):
		drop_held()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("show_info"):
		_request_info()
		get_viewport().set_input_as_handled()


## Umsehen um `relative` Pixel (Maus oder Wischen), `factor` skaliert zusätzlich.
func look(relative: Vector2, factor: float = 1.0) -> void:
	if not input_enabled:
		return
	var sensitivity: float = mouse_sensitivity * Settings.mouse_sensitivity * factor
	rotate_y(-relative.x * sensitivity)
	_head.rotate_x(-relative.y * sensitivity)
	var max_pitch: float = deg_to_rad(max_pitch_degrees)
	_head.rotation.x = clampf(_head.rotation.x, -max_pitch, max_pitch)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	var input_dir: Vector2 = Vector2.ZERO
	if input_enabled:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var target: Vector3 = direction * walk_speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	move_and_slide()
	_update_steps(delta)


func _update_steps(delta: float) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or speed < 0.1:
		_step_distance = 0.0
		return
	_step_distance += speed * delta
	if _step_distance >= step_length:
		_step_distance -= step_length
		_step_player.pitch_scale = 1.0 + randf_range(-step_pitch_variation, step_pitch_variation)
		_step_player.play()


func _process(_delta: float) -> void:
	if input_enabled:
		_update_prompt(false)


func is_holding() -> bool:
	return held != null


func hold(workpiece: Workpiece) -> void:
	held = workpiece
	_hand_visual.visible = true
	_hand_visual.show_workpiece(workpiece)
	EventBus.held_workpiece_changed.emit(held)


## Gibt das gehaltene Werkstück ab (z. B. an eine Station) und leert die Hand.
func take_held() -> Workpiece:
	var workpiece: Workpiece = held
	held = null
	_hand_visual.visible = false
	EventBus.held_workpiece_changed.emit(null)
	return workpiece


## Legt das Werkstück dort ab, wohin der Spieler schaut (oder vor die Füße).
func drop_held() -> void:
	if held == null:
		return
	var drop_position: Vector3
	if _ray.is_colliding() and _ray.get_collision_normal().y > 0.5:
		drop_position = _ray.get_collision_point() + Vector3.UP * drop_surface_offset
	else:
		drop_position = global_position - global_basis.z * drop_distance
	var workpiece: Workpiece = take_held()
	spawn_dropped_workpiece(workpiece, drop_position, rotation.y)
	EventBus.notification_posted.emit(tr("MSG_DROPPED") % workpiece.order_id)


## Legt ein Werkstück als aufhebbares Objekt in die Welt (auch beim Laden).
func spawn_dropped_workpiece(workpiece: Workpiece, at: Vector3, rotation_y: float) -> DroppedWorkpiece:
	var item: DroppedWorkpiece = DROPPED_WORKPIECE_SCENE.instantiate() as DroppedWorkpiece
	item.workpiece = workpiece
	get_parent().add_child(item)
	item.global_position = at
	item.rotation.y = rotation_y
	return item


func _update_prompt(force: bool) -> void:
	var collider: Object = _ray.get_collider() if _ray.is_colliding() else null
	_current_interactable = Interactable.find_on(collider)
	if _current_interactable == null:
		_set_prompt("", "", false)
		return
	_set_prompt(
		tr(_current_interactable.display_name),
		_current_interactable.get_prompt(self),
		_current_interactable.has_info(),
		force
	)


func _set_prompt(title: String, prompt: String, has_info: bool, force: bool = false) -> void:
	if not force and title == _last_title and prompt == _last_prompt:
		return
	_last_title = title
	_last_prompt = prompt
	EventBus.interaction_prompt_changed.emit(title, prompt, has_info)


func _request_info() -> void:
	if _current_interactable != null and _current_interactable.has_info():
		EventBus.info_requested.emit(
			tr(_current_interactable.display_name), tr(_current_interactable.info_text)
		)
	else:
		EventBus.info_requested.emit("", "")

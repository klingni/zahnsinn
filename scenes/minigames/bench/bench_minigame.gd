class_name BenchMinigame
extends Minigame
## Basis der Handgriffe, die direkt am Arbeitsplatz in 3D stattfinden.
##
## `stage` liegt auf der Station (Ursprung = Bodenmitte, vorn = +Z), dort baut
## das Minispiel seine Werkzeuge auf. Bedienung: [E] halten bzw. Maustaste,
## Mausbewegung oder Wischen als Dosierung, [F] fertig, [Q] weggehen.

signal cancelled

## Arbeitsfläche der Werkbänke (m).
const BENCH_HEIGHT: float = 0.9
const TOUCH_CONFIRM_KEY: String = "TOUCH_DONE"
const LOOP_BUS: StringName = &"Effects"
const LOOP_VOLUME_DB: float = -10.0
const DRAG_SENSITIVITY: float = 0.0035

var view: BenchView
var stage: Node3D
var overlay: BenchOverlay
var _holding: bool = false
## Liegt ein anderes Fenster darüber, ruhen die Hände.
var _input_enabled: bool = true
var _loop: AudioStreamPlayer


func begin(p_context: Dictionary) -> void:
	context = p_context
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view = context.get(CONTEXT_BENCH_VIEW) as BenchView
	if view == null:
		view = BenchView.new()
		add_child(view)
		view.open(context.get(CONTEXT_STATION) as Station)
	stage = Node3D.new()
	add_child(stage)
	stage.global_transform = view.global_transform
	overlay = BenchOverlay.new()
	add_child(overlay)
	EventBus.bench_confirm_changed.emit(TOUCH_CONFIRM_KEY)
	EventBus.bench_dragged.connect(drag)
	EventBus.bench_input_changed.connect(_on_input_enabled_changed)
	_start()


## Werkzeug betätigen oder loslassen.
func set_holding(value: bool) -> void:
	if _holding == value or _done:
		return
	_holding = value
	if value:
		_on_pressed()
	else:
		_on_released()


## Maus- oder Fingerbewegung in Pixeln.
func drag(_relative: Vector2) -> void:
	pass


## [F]: Handgriff abschließen.
func confirm() -> void:
	pass


func _on_pressed() -> void:
	pass


func _on_released() -> void:
	pass


## Beschriftung der zweiten Taste: „[F] …“ am PC, Kurztext auf dem Handy.
func set_confirm(text_key: String, touch_key: String) -> void:
	overlay.set_confirm(tr(text_key))
	EventBus.bench_confirm_changed.emit(touch_key)


## Handgriffe, die von selbst enden, brauchen keine zweite Taste.
func hide_confirm() -> void:
	overlay.set_confirm("")
	EventBus.bench_confirm_changed.emit("")


## Arbeitsgeräusch vorbereiten (läuft nur, solange `set_loop_playing(true)` gilt).
func add_loop_sound(stream: AudioStream) -> void:
	if _loop == null:
		_loop = AudioStreamPlayer.new()
		_loop.bus = LOOP_BUS
		_loop.volume_db = LOOP_VOLUME_DB
		add_child(_loop)
	_loop.stream = stream


func set_loop_playing(is_playing: bool) -> void:
	if _loop != null and _loop.is_inside_tree() and _loop.playing != is_playing:
		_loop.playing = is_playing


## Zusatzhinweis zur Dosierung, passend zu Maus oder Finger.
func _get_drag_hint() -> String:
	return tr("BENCH_DRAG_TOUCH") if Settings.is_touch_enabled() else tr("BENCH_DRAG_MOUSE")


func _on_input_enabled_changed(is_enabled: bool) -> void:
	_input_enabled = is_enabled
	set_holding(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_holding(false)


func _unhandled_input(event: InputEvent) -> void:
	if _done or not _input_enabled:
		return
	var is_touch: bool = Settings.is_touch_enabled()
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		if not is_touch:
			drag(motion.relative)
		return
	# Auf dem Handy erzeugt jede Berührung auch einen Mausklick; am PC fängt
	# der erste Klick nur die Maus wieder ein (z. B. nach Esc im Browser).
	if event is InputEventMouseButton and (is_touch or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED):
		return
	if event.is_action_pressed("interact"):
		set_holding(true)
	elif event.is_action_released("interact"):
		set_holding(false)
	elif event.is_action_pressed("bench_confirm"):
		get_viewport().set_input_as_handled()
		confirm()
	elif event.is_action_pressed("drop"):
		get_viewport().set_input_as_handled()
		cancelled.emit()

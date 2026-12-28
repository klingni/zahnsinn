class_name CastPourMinigame
extends BenchMinigame
## Auf dem Rüttler ausgießen: Portion für Portion mit dem Spatel an einem Ende
## der Abformung zugeben, der Gips fließt von dort Zahn für Zahn weiter. Zu
## schnell nachgeben schließt Luft ein; die Rüttelstärke bestimmt, wie schnell
## der Gips fließt. Eine Blase im Stumpf macht das Modell unbrauchbar.

const CAVITY_COUNT: int = 5
## Der präparierte Molar liegt am Ende des Zahnbogens (wie im Sägemodell).
const DIE_INDEX: int = 4
## Gipsmenge je Spatelportion (Einheiten der Simulation).
const PORTION: float = 12.5
## Zufluss (Einheiten/s) bei ganz gekipptem Spatel.
const MAX_RATE: float = 18.0
const RATE_EXPONENT: float = 1.3
const POUR_START: float = 0.2
const TILT_MIN: float = 0.3
const TILT_DEFAULT: float = 0.42
const TILT_SPEED: float = 3.0
## Der Gips kommt beim Halten von selbst immer schneller ins Rutschen.
const TILT_CREEP: float = 0.24
const TILT_DEGREES: float = 46.0
## Verarbeitungszeit des Gipses (5 min) und wie schnell sie vergeht.
const WORKING_SECONDS: float = 300.0
const WORKING_SPEED: float = 6.0
## Auch wer beim Rühren trödelt, kann noch anfangen zu gießen.
const MIN_WORKING_SECONDS: float = 60.0
const END_SECONDS: float = 0.9
## Zum Schluss kommt beim Sägemodell die gepinnte Sockelplatte auf den Gips.
const PLATE_SECONDS: float = 1.5
const PLATE_LOWER_SECONDS: float = 0.8
const PLATE_START_Y: float = 0.2
const PLATE_END_Y: float = PlasterProps.TRAY_RIM_Y + 0.017

const TRAY_POSITION: Vector3 = Vector3(0.18, 1.107, -0.14)
const CUP_POSITION: Vector3 = Vector3(0.405, BENCH_HEIGHT, 0.03)
const EYE: Vector3 = Vector3(0.24, 1.63, 0.26)
const LOOK_AT: Vector3 = Vector3(0.245, 1.07, -0.095)
const FOV: float = 40.0
## Spatelspitze über dem Einguss (relativ zum Löffel) und im Becher.
const HOVER: Vector3 = Vector3(0.036, 0.085, -0.04)
const ABOVE_CUP: Vector3 = Vector3(0.39, 1.12, 0.02)
const IN_CUP: Vector3 = Vector3(0.39, 1.0, 0.02)
const MOVE_SECONDS: float = 0.2
const SPATULA_YAW_DEGREES: float = 62.0
const DIP_DEGREES: float = 50.0
const STREAM_RADIUS: float = 0.0045
const LUMP_SCALE: Vector3 = Vector3(0.015, 0.013, 0.032)
const BUBBLE_RADIUS: float = 0.0085
const AIR_COLOR: Color = Color(1.0, 1.0, 1.0)
## Zittern des Löffels je Rüttelstärke (m).
const SHAKE: Array[float] = [0.0, 0.0007, 0.0016]
const VIBRATOR_SOUND: AudioStream = preload("res://audio/loop_vibrator.wav")

var simulation: PourSimulation
## Gips auf dem Spatel.
var portion: float = PORTION
var _working_seconds: float = WORKING_SECONDS
var _is_refilling: bool = false
var _tilt: float = 0.0
var _tilt_level: float = TILT_DEFAULT
var _end_left: float = END_SECONDS
var _tray: Node3D
var _strand: PlasterStrand
var _bubbles: Array[MeshInstance3D] = []
var _spatula: Node3D
var _lump: MeshInstance3D
var _stream: MeshInstance3D
var _plate: Node3D


func _start() -> void:
	var has_die: bool = bool(context.get(CONTEXT_HAS_DIE, false))
	simulation = PourSimulation.new(CAVITY_COUNT, DIE_INDEX if has_die else -1)
	_working_seconds = maxf(float(context.get(CONTEXT_WORKING_SECONDS, WORKING_SECONDS)), MIN_WORKING_SECONDS)
	view.focus(EYE, LOOK_AT, FOV)
	_build_tray(has_die)
	_build_spatula()
	add_loop_sound(VIBRATOR_SOUND)
	set_confirm("BENCH_CONFIRM_VIBRATOR", "TOUCH_VIBRATOR")
	set_vibration(simulation.vibration)
	_update_tools()


func _build_tray(has_die: bool) -> void:
	_tray = Node3D.new()
	_tray.position = TRAY_POSITION
	stage.add_child(_tray)
	_tray.add_child(PlasterProps.impression_tray())
	var plaster: Color = get_gypsum().preview_color
	_strand = PlasterStrand.create(plaster)
	_tray.add_child(_strand)
	for i: int in CAVITY_COUNT:
		var bubble: MeshInstance3D = PlasterProps.blob(AIR_COLOR)
		bubble.position = PlasterProps.get_arch_point((i + 0.5) / CAVITY_COUNT, PlasterProps.TRAY_RIM_Y - 0.003)
		_bubbles.append(bubble)
		_tray.add_child(bubble)
	if has_die:
		var ring: MeshInstance3D = PlasterProps.die_ring()
		ring.position = PlasterProps.get_arch_point((DIE_INDEX + 0.5) / CAVITY_COUNT, PlasterProps.TRAY_RIM_Y + 0.001)
		_tray.add_child(ring)
		var label: Label3D = BenchProps.make_label(tr("MINIGAME_POUR_DIE"), 48, 0.00026, BenchProps.PETROL)
		label.position = Vector3(0.0, PlasterProps.TRAY_RIM_Y + 0.003, -0.004)
		label.rotation.x = -PI * 0.5
		_tray.add_child(label)
	var left: BenchHand = BenchHand.create(BenchHand.HandSide.LEFT, PlasterProps.TRAY_GRIP_RADIUS)
	left.position = Vector3(0.0, 0.008, PlasterProps.TRAY_GRIP_Z)
	left.rotation.x = PI * 0.5
	_tray.add_child(left)


func _build_spatula() -> void:
	var plaster: Color = get_gypsum().preview_color
	var cup: Node3D = PlasterProps.mixing_cup()
	cup.position = CUP_POSITION
	stage.add_child(cup)
	var level: float = VacuumMixMinigame.PASTE_LEVEL
	var content: MeshInstance3D = BenchProps.unit_column(PlasterProps.get_cup_radius(level), plaster)
	content.position.y = PlasterProps.CUP_FLOOR_Y
	content.scale.y = level - PlasterProps.CUP_FLOOR_Y
	cup.add_child(content)
	_spatula = Node3D.new()
	_spatula.position = TRAY_POSITION + HOVER
	stage.add_child(_spatula)
	_spatula.add_child(PlasterProps.spatula())
	_lump = PlasterProps.blob(plaster)
	_lump.position = Vector3(0.0, 0.004, 0.034)
	_spatula.add_child(_lump)
	var right: BenchHand = BenchHand.create(BenchHand.HandSide.RIGHT, PlasterProps.SPATULA_GRIP_RADIUS)
	right.position.z = PlasterProps.SPATULA_GRIP_Z
	right.rotation.x = PI * 0.5
	_spatula.add_child(right)
	_stream = BenchProps.unit_column(STREAM_RADIUS, plaster)
	stage.add_child(_stream)


func drag(relative: Vector2) -> void:
	if _holding:
		_tilt_level = clampf(_tilt_level + relative.y * DRAG_SENSITIVITY, TILT_MIN, 1.0)


func _on_released() -> void:
	_tilt_level = TILT_DEFAULT


## [F]: Rüttler eine Stufe weiter (Aus → Mittel → Stark → Aus).
func confirm() -> void:
	set_vibration((simulation.vibration + 1) % PourSimulation.Vibration.size())


func set_vibration(level: int) -> void:
	simulation.vibration = level as PourSimulation.Vibration
	set_loop_playing(simulation.vibration != PourSimulation.Vibration.OFF)
	_update_hint()


func _process(delta: float) -> void:
	if _done:
		return
	if simulation.is_full() or _working_seconds <= 0.0:
		if simulation.is_full() and simulation.die_index >= 0 and not simulation.has_die_bubble():
			_lower_plate()
		_end_left -= delta
		if _end_left <= 0.0:
			finish_pour()
			return
	else:
		_working_seconds = maxf(_working_seconds - delta * WORKING_SPEED, 0.0)
		_advance_spatula(delta)
	_update_hint()
	_update_tools()


func _advance_spatula(delta: float) -> void:
	var is_pouring: bool = _holding and not _is_refilling
	if is_pouring:
		_tilt_level = minf(_tilt_level + TILT_CREEP * delta, 1.0)
	_tilt = move_toward(_tilt, _tilt_level if is_pouring else 0.0, TILT_SPEED * delta)
	if _is_refilling:
		return
	var amount: float = minf(get_rate(_tilt) * delta, portion)
	simulation.pour(amount, delta)
	portion -= amount
	if portion <= 0.0:
		_refill()


## Zufluss in Einheiten/s bei dieser Kippung (0–1).
static func get_rate(tilt: float) -> float:
	var opening: float = clampf((tilt - POUR_START) / (1.0 - POUR_START), 0.0, 1.0)
	return MAX_RATE * pow(opening, RATE_EXPONENT)


## Fließt gerade mehr zu, als der Rüttler verteilen kann?
func is_too_fast() -> bool:
	return not _is_refilling and get_rate(_tilt) > PourSimulation.FLOW_CAPACITY[simulation.vibration]


## Neue Portion aus dem Becher holen.
func _refill() -> void:
	_is_refilling = true
	_tilt = 0.0
	_tilt_level = TILT_DEFAULT
	var tween: Tween = _spatula.create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_spatula, "position", ABOVE_CUP, MOVE_SECONDS * 1.4)
	tween.tween_property(_spatula, "position", IN_CUP, MOVE_SECONDS)
	tween.tween_callback(func() -> void: portion = PORTION)
	tween.tween_property(_spatula, "position", ABOVE_CUP, MOVE_SECONDS)
	tween.tween_property(_spatula, "position", TRAY_POSITION + HOVER, MOVE_SECONDS * 1.4)
	tween.tween_callback(func() -> void: _is_refilling = false)


## Gepinnte Sockelplatte mit den Pins nach unten in den weichen Gips setzen.
func _lower_plate() -> void:
	if _plate != null:
		return
	_end_left = PLATE_SECONDS
	_spatula.visible = false
	_plate = SawProps.pinned_plate()
	_plate.rotation.z = PI
	_plate.position.y = PLATE_START_Y
	_tray.add_child(_plate)
	var tween: Tween = _plate.create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_plate, "position:y", PLATE_END_Y, PLATE_LOWER_SECONDS)


## Gießen beenden und bewerten (auch für Tests).
func finish_pour() -> void:
	context[CONTEXT_WORKING_SECONDS] = _working_seconds
	if simulation.has_die_bubble():
		_fail("MSG_CAST_DIE_BUBBLE")
	else:
		_finish(simulation.get_score())


func _update_hint() -> void:
	var left: int = ceili(_working_seconds)
	var vibration_key: String = "MINIGAME_POUR_VIB_" + String(PourSimulation.Vibration.keys()[simulation.vibration])
	overlay.set_task(str(context.get(CONTEXT_STAGE_TEXT, "")), tr("BENCH_POUR_GOAL") % [tr(vibration_key), left / 60, left % 60])
	if simulation.is_full():
		overlay.set_action(tr("BENCH_POUR_FULL") if _plate == null else tr("BENCH_POUR_PLATE"))
	elif _working_seconds <= 0.0:
		overlay.set_action(tr("BENCH_POUR_SET"))
	elif is_too_fast():
		overlay.set_action(tr("BENCH_POUR_TOO_FAST"), _get_drag_hint())
	else:
		overlay.set_action(tr("BENCH_POUR_POUR"), _get_drag_hint())


func _update_tools() -> void:
	var shake: float = SHAKE[simulation.vibration]
	_tray.position = TRAY_POSITION + Vector3(randf_range(-shake, shake), randf_range(0.0, shake), randf_range(-shake, shake))
	_update_plaster()
	var angle: float = TILT_DEGREES * _tilt
	if _is_refilling:
		# Beim Eintauchen steht der Griff steil nach oben
		angle = DIP_DEGREES * (1.0 - smoothstep(IN_CUP.y, ABOVE_CUP.y, _spatula.position.y))
	_spatula.rotation = Vector3(deg_to_rad(-angle), deg_to_rad(SPATULA_YAW_DEGREES), 0.0)
	var fill: float = pow(clampf(portion / PORTION, 0.0, 1.0), 1.0 / 3.0)
	_lump.visible = portion > 0.0
	_lump.scale = (LUMP_SCALE * fill).max(Vector3.ONE * 0.0005)
	var is_flowing: bool = not _is_refilling and _tilt > POUR_START and not simulation.is_full()
	_stream.visible = is_flowing
	var tip: Vector3 = _spatula.position
	var bottom: float = TRAY_POSITION.y + PlasterProps.TRAY_FLOOR_Y
	_stream.position = Vector3(tip.x, bottom, tip.z)
	var width: float = lerpf(0.6, 1.5, _tilt)
	_stream.scale = Vector3(width, maxf(tip.y - bottom, 0.001), width)


## Füllstand der Rinne; eingeschlossene Luft steigt als Blasen auf.
func _update_plaster() -> void:
	_strand.update(simulation)
	for i: int in CAVITY_COUNT:
		var air: float = clampf(simulation.air[i] / PourSimulation.AIR_LIMIT, 0.0, 1.0)
		var bubble: MeshInstance3D = _bubbles[i]
		bubble.visible = air > 0.05
		bubble.scale = Vector3.ONE * BUBBLE_RADIUS * maxf(air, 0.05)
		if simulation.bubbles[i]:
			PlasterProps.tint(bubble, BenchProps.RING)

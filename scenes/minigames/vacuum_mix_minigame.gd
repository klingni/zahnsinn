class_name VacuumMixMinigame
extends BenchMinigame
## Anmischen: Pulver ins Wasser einstreuen, kurz einsumpfen lassen, von Hand
## vorspateln, bis alles benetzt ist, dann Deckel drauf und unter Vakuum rühren
## – und im empfohlenen Zeitfenster stoppen. Die Geräteuhr läuft schneller als
## die echte Zeit. Ab dem Rühren läuft die Verarbeitungszeit des Gipses.

enum Phase { POWDER, SOAK, SPATULA, MIXING }

## So oft muss der Spatel herum, bis das Pulver ganz benetzt ist.
const SPATULA_STROKES: int = 6
## Runden pro Sekunde beim bloßen Halten und je Pixel Bewegung.
const HOLD_STROKES: float = 0.8
const DRAG_STROKES: float = 0.0025
## Nicht benetztes Pulver gibt Klumpen: mindestens dieser Anteil der Punkte bleibt.
const DRY_MIN_FACTOR: float = 0.5
const SPRINKLE_SECONDS: float = 1.8
const SOAK_SECONDS: float = 1.6
## Gerätesekunden pro echter Sekunde.
const DEVICE_SPEED: float = 5.0
## So viele Gerätesekunden dauert es, bis das volle Vakuum anliegt.
const VACUUM_BUILD_SECONDS: float = 6.0
## Außerhalb des empfohlenen Bereichs: 0 Punkte nach so vielen Sekunden.
const ZERO_AFTER_SECONDS: float = 20.0
const MAX_DEVICE_SECONDS: float = 90.0

const CUP_POSITION: Vector3 = Vector3(-0.01, BENCH_HEIGHT, 0.12)
const EYE: Vector3 = Vector3(0.02, 1.52, 0.52)
const LOOK_AT: Vector3 = Vector3(0.035, 0.99, 0.1)
const FOV: float = 44.0
## Anmischgerät: Lage auf dem Tisch (wie im Stationsmodell) und Teile daran.
const MIXER_POSITION: Vector3 = Vector3(0.47, BENCH_HEIGHT, -0.19)
const MIXER_YAW_DEGREES: float = -8.0
const MIXER_CUP: Vector3 = Vector3(0.0, 0.058, 0.04)
const MIXER_DIAL: Vector3 = Vector3(0.0, 0.425, 0.139)
const MIXER_TIMER: Vector3 = Vector3(0.0, 0.492, 0.055)
const MIXER_EYE: Vector3 = Vector3(0.36, 1.4, 0.64)
const MIXER_LOOK_AT: Vector3 = Vector3(0.45, 1.165, -0.15)
const MIXER_FOV: float = 45.0
const DOCK_SECONDS: float = 0.55
## Zeigerstellung ohne und mit vollem Vakuum, davor der grüne Bereich.
const NEEDLE_ZERO: float = 2.2
const NEEDLE_FULL: float = -1.9
const NEEDLE_GOOD: float = -1.45
const NEEDLE_LIMIT: float = -2.2
const WATER_LEVEL: float = 0.036
const PASTE_LEVEL: float = 0.066
## Schale beim Einstreuen: Ausgusskante relativ zum Becher.
const DISH_LIP: Vector3 = Vector3(0.03, 0.2, 0.0)
const DISH_TILT_DEGREES: float = 52.0
const DISH_SPEED: float = 2.5
const STIR_RADIUS: float = 0.03
const STIR_PITCH_DEGREES: float = -64.0
const STIR_YAW_DEGREES: float = 50.0
const LUMP_COUNT: int = 9
const LUMP_SIZE: float = 0.013
const SPIN_SPEED: float = 24.0
const POWDER_SOUND: AudioStream = preload("res://audio/loop_powder.wav")
const MIXER_SOUND: AudioStream = preload("res://audio/loop_mill.wav")

var phase: Phase = Phase.POWDER
## Spatelrunden (0 bis `SPATULA_STROKES`).
var strokes: float = 0.0
var device_seconds: float = 0.0
var _powder_left: float = 1.0
var _soak_left: float = SOAK_SECONDS
var _dish_tilt: float = 0.0
var _is_docked: bool = false
var _dry_color: Color
var _wet_color: Color
var _cup: Node3D
var _content: MeshInstance3D
var _island: MeshInstance3D
var _lumps: Array[MeshInstance3D] = []
var _dish: Node3D
var _dish_heap: MeshInstance3D
var _grains: CPUParticles3D
var _spatula: Node3D
var _lid: Node3D
var _fork: Node3D
var _needle: Node3D
var _timer: Label3D


func _start() -> void:
	_wet_color = get_gypsum().preview_color
	_dry_color = _wet_color.lerp(Color.WHITE, 0.45)
	view.focus(EYE, LOOK_AT, FOV)
	_build_cup()
	_build_dish()
	_build_spatula()
	_build_mixer()
	add_loop_sound(POWDER_SOUND)
	_update_hint()
	_update_tools()


func _build_cup() -> void:
	_cup = Node3D.new()
	_cup.position = CUP_POSITION
	stage.add_child(_cup)
	_cup.add_child(PlasterProps.mixing_cup())
	_content = BenchProps.unit_column(1.0, Color.WHITE)
	_content.position.y = PlasterProps.CUP_FLOOR_Y
	_cup.add_child(_content)
	_island = BenchProps.heap(_dry_color)
	_cup.add_child(_island)
	for i: int in LUMP_COUNT:
		var lump: MeshInstance3D = PlasterProps.blob(_dry_color)
		_lumps.append(lump)
		_cup.add_child(lump)
	var left: BenchHand = BenchHand.create(BenchHand.HandSide.LEFT, PlasterProps.CUP_GRIP_RADIUS)
	left.position.y = 0.062
	_cup.add_child(left)
	_lid = Node3D.new()
	_lid.position.y = PlasterProps.CUP_HEIGHT
	_lid.visible = false
	_cup.add_child(_lid)
	_lid.add_child(PlasterProps.cup_lid())
	_fork = PlasterProps.drive_fork()
	_lid.add_child(_fork)


## Wägeschale mit dem Pulver; Ursprung = Kante, über die es rieselt.
func _build_dish() -> void:
	_dish = Node3D.new()
	_dish.position = CUP_POSITION + DISH_LIP
	stage.add_child(_dish)
	var bowl: Node3D = BenchProps.dish()
	bowl.position = Vector3(BenchProps.DISH_RADIUS, -0.045, 0.0)
	_dish.add_child(bowl)
	_dish_heap = BenchProps.heap(_dry_color)
	_dish_heap.position.y = 0.008
	bowl.add_child(_dish_heap)
	var right: BenchHand = BenchHand.create(BenchHand.HandSide.RIGHT, 0.008)
	right.position = Vector3(BenchProps.DISH_RADIUS * 2.0 - 0.002, -0.006, 0.0)
	right.rotation.x = PI * 0.5
	_dish.add_child(right)
	_grains = BenchProps.powder_particles(_dry_color)
	_grains.position = CUP_POSITION + DISH_LIP
	stage.add_child(_grains)


func _build_spatula() -> void:
	_spatula = Node3D.new()
	stage.add_child(_spatula)
	_spatula.add_child(PlasterProps.spatula())
	var right: BenchHand = BenchHand.create(BenchHand.HandSide.RIGHT, PlasterProps.SPATULA_GRIP_RADIUS)
	right.position.z = PlasterProps.SPATULA_GRIP_Z
	right.rotation.x = PI * 0.5
	_spatula.add_child(right)


func _build_mixer() -> void:
	var mixer: Node3D = Node3D.new()
	mixer.transform = _get_mixer_transform()
	stage.add_child(mixer)
	var dial: Node3D = Node3D.new()
	dial.position = MIXER_DIAL
	dial.rotation.x = PI * 0.5
	mixer.add_child(dial)
	dial.add_child(PlasterProps.gauge_zone(NEEDLE_GOOD, NEEDLE_LIMIT))
	_needle = PlasterProps.gauge_needle()
	dial.add_child(_needle)
	var clock: Node3D = PlasterProps.timer_display()
	clock.position = MIXER_TIMER
	mixer.add_child(clock)
	_timer = BenchProps.make_label("", 64, 0.0006, PowderWeighMinigame.DIGIT_COLOR)
	_timer.position = Vector3(0.0, 0.033, 0.0295)
	clock.add_child(_timer)


static func _get_mixer_transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(MIXER_YAW_DEGREES)), MIXER_POSITION)


func drag(relative: Vector2) -> void:
	if _holding and phase == Phase.SPATULA:
		_stir(relative.length() * DRAG_STROKES)


func _on_pressed() -> void:
	match phase:
		Phase.SPATULA:
			if is_wetted():
				toggle_mixing()
		Phase.MIXING:
			if _is_docked:
				stop()


## [F]: Deckel drauf (auch vorzeitig – dann bleiben Klumpen) bzw. Stopp.
func confirm() -> void:
	if phase == Phase.SPATULA or (phase == Phase.MIXING and _is_docked):
		toggle_mixing()


func is_wetted() -> bool:
	return strokes >= SPATULA_STROKES


## Eine ganze Runde mit dem Spatel.
func spatula_stroke() -> void:
	if phase != Phase.MIXING:
		_stir(1.0)


func _stir(amount: float) -> void:
	var was_wetted: bool = is_wetted()
	strokes = minf(strokes + amount, SPATULA_STROKES)
	if is_wetted() and not was_wetted:
		_update_hint()


func toggle_mixing() -> void:
	if phase == Phase.MIXING:
		stop()
		return
	phase = Phase.MIXING
	set_holding(false)
	_dish.visible = false
	_spatula.visible = false
	_lid.visible = true
	view.focus(MIXER_EYE, MIXER_LOOK_AT, MIXER_FOV)
	var target: Transform3D = _get_mixer_transform() * Transform3D(Basis.IDENTITY, MIXER_CUP)
	var tween: Tween = _cup.create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_cup, "position", target.origin, DOCK_SECONDS)
	tween.tween_callback(_on_docked)
	_update_hint()


func _on_docked() -> void:
	_is_docked = true
	add_loop_sound(MIXER_SOUND)
	set_loop_playing(true)
	_update_hint()


func stop() -> void:
	context[CONTEXT_WORKING_SECONDS] = CastPourMinigame.WORKING_SECONDS - device_seconds
	_finish(get_score())


func get_score() -> float:
	var gypsum: GypsumData = get_gypsum()
	var timing: float = MinigameRules.score_range(
		device_seconds, gypsum.mix_seconds_min, gypsum.mix_seconds_max, ZERO_AFTER_SECONDS
	)
	return timing * lerpf(DRY_MIN_FACTOR, 1.0, strokes / SPATULA_STROKES)


func _process(delta: float) -> void:
	if _done:
		return
	match phase:
		Phase.POWDER:
			_sprinkle(delta)
		Phase.SOAK:
			_dish_tilt = move_toward(_dish_tilt, 0.0, DISH_SPEED * delta)
			_soak_left -= delta
			if _soak_left <= 0.0:
				phase = Phase.SPATULA
				_update_hint()
		Phase.SPATULA:
			if _holding and not is_wetted():
				_stir(HOLD_STROKES * delta)
		Phase.MIXING:
			if _is_docked:
				device_seconds += delta * DEVICE_SPEED
				_fork.rotation.y += SPIN_SPEED * delta
				if device_seconds >= MAX_DEVICE_SECONDS:
					stop()
	_update_tools()


func _sprinkle(delta: float) -> void:
	_dish_tilt = move_toward(_dish_tilt, 1.0 if _holding else 0.0, DISH_SPEED * delta)
	var is_flowing: bool = _dish_tilt > 0.6
	set_loop_playing(is_flowing)
	_grains.emitting = is_flowing
	if is_flowing:
		_powder_left = maxf(_powder_left - delta / SPRINKLE_SECONDS, 0.0)
	if _powder_left <= 0.0:
		phase = Phase.SOAK
		set_loop_playing(false)
		_grains.emitting = false
		_update_hint()


func _update_hint() -> void:
	var gypsum: GypsumData = get_gypsum()
	var title: String = str(context.get(CONTEXT_STAGE_TEXT, ""))
	if phase == Phase.MIXING:
		overlay.set_task(title, tr("BENCH_MIX_RECIPE") % [
			tr(gypsum.display_name), roundi(gypsum.mix_seconds_min), roundi(gypsum.mix_seconds_max),
		])
		set_confirm("BENCH_CONFIRM_STOP", "TOUCH_STOP")
		overlay.set_action(tr("BENCH_MIX_STOP") if _is_docked else tr("BENCH_WEIGH_MOVING"))
		return
	overlay.set_task(title, tr("BENCH_MIX_GOAL"))
	set_confirm("BENCH_CONFIRM_LID", "TOUCH_LID")
	match phase:
		Phase.POWDER:
			overlay.set_action(tr("BENCH_MIX_SPRINKLE"))
		Phase.SOAK:
			overlay.set_action(tr("BENCH_MIX_SOAK"))
		Phase.SPATULA:
			if is_wetted():
				overlay.set_action(tr("BENCH_MIX_LID"))
			else:
				overlay.set_action(tr("BENCH_MIX_STIR"), tr("BENCH_MIX_STIR_TOUCH") if Settings.is_touch_enabled() else tr("BENCH_MIX_STIR_MOUSE"))


func _update_tools() -> void:
	_update_content()
	_dish.visible = phase == Phase.POWDER or (phase == Phase.SOAK and _dish_tilt > 0.0)
	_dish.rotation.z = deg_to_rad(DISH_TILT_DEGREES) * _dish_tilt
	var fill: float = pow(_powder_left, 1.0 / 3.0)
	_dish_heap.visible = _powder_left > 0.0
	_dish_heap.scale = Vector3(0.076, 0.058, 0.076) * maxf(fill, 0.01)
	_spatula.visible = phase == Phase.SPATULA
	var angle: float = strokes * TAU
	_spatula.position = _cup.position + Vector3(cos(angle) * STIR_RADIUS, 0.03, sin(angle) * STIR_RADIUS)
	_spatula.rotation = Vector3(deg_to_rad(STIR_PITCH_DEGREES), deg_to_rad(STIR_YAW_DEGREES), 0.0)
	var vacuum: float = clampf(device_seconds / VACUUM_BUILD_SECONDS, 0.0, 1.0)
	_needle.rotation.y = lerpf(NEEDLE_ZERO, NEEDLE_FULL, vacuum)
	_timer.text = tr("BENCH_MIX_TIMER") % floori(device_seconds)


## Vom Wasser über die Pulverinsel und Klumpen zum glatten Brei.
func _update_content() -> void:
	var added: float = 1.0 - _powder_left
	var wetted: float = strokes / SPATULA_STROKES
	var level: float = lerpf(WATER_LEVEL, PASTE_LEVEL, added)
	var radius: float = PlasterProps.get_cup_radius(level)
	_content.scale = Vector3(radius, level - PlasterProps.CUP_FLOOR_Y, radius)
	var soaked: Color = BenchProps.WATER.lerp(_dry_color.darkened(0.12), smoothstep(0.3, 1.0, added))
	PlasterProps.tint(_content, soaked.lerp(_wet_color, wetted))
	# Trockene Insel, die beim Einsumpfen nach und nach versinkt
	var sunk: float = 1.0 - clampf(_soak_left / SOAK_SECONDS, 0.0, 1.0)
	var island: float = pow(added, 0.5) * (1.0 - sunk)
	_island.visible = island > 0.02 and phase != Phase.MIXING
	_island.position.y = level - 0.002
	_island.scale = Vector3(radius * 0.85, 0.026, radius * 0.85) * maxf(island, 0.01)
	for i: int in LUMP_COUNT:
		var lump: MeshInstance3D = _lumps[i]
		var size: float = clampf(1.3 - wetted * 1.5 + 0.2 * sin(i * 2.4), 0.0, 1.0) * LUMP_SIZE
		lump.visible = phase == Phase.SPATULA and size > 0.001
		var distance: float = radius * (0.25 + 0.55 * fposmod(i * 0.618, 1.0))
		var angle: float = i * 2.4 + strokes * TAU * 0.6
		lump.position = Vector3(cos(angle) * distance, level, sin(angle) * distance)
		lump.scale = Vector3(size, size * 0.55, size * 0.8).max(Vector3.ONE * 0.0005)

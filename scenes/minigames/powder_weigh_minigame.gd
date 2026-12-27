class_name PowderWeighMinigame
extends BenchMinigame
## Pulver abwiegen: mit der Schaufel Gips aus dem Eimer holen und in die
## Wägeschale rieseln lassen, bis die Waage das Zielgewicht zeigt. Eine
## Schaufel ist nie genau gleich voll; zu viel lässt sich wieder zurücknehmen.

enum Phase { EMPTY, MOVING, LOADED }

## Eine Schaufel fasst diesen Anteil der Zielmenge.
const SCOOP_MIN_SHARE: float = 0.32
const SCOOP_MAX_SHARE: float = 0.44
## Rieseltempo in g/s bei ganz gekippter Schaufel und 100 g Zielmenge.
const MAX_RATE: float = 30.0
const REFERENCE_G: float = 100.0
const RATE_EXPONENT: float = 2.0
const POUR_START: float = 0.2
const TILT_MIN: float = 0.3
const TILT_DEFAULT: float = 0.52
const TILT_SPEED: float = 3.0
const TILT_DEGREES: float = 48.0
## Volle Punkte innerhalb ±1 g, keine mehr ab 10 g daneben.
const TOLERANCE_G: float = 1.0
const ZERO_AT_G: float = 10.0
## Zurücknehmen: so viel Gramm höchstens auf einmal.
const REMOVE_MAX_G: float = 6.0

const SCALE_POSITION: Vector3 = Vector3(0.1, BENCH_HEIGHT, 0.08)
const TUB_POSITION: Vector3 = Vector3(-0.2, BENCH_HEIGHT, 0.1)
const EYE: Vector3 = Vector3(0.0, 1.42, 0.74)
const LOOK_AT: Vector3 = Vector3(-0.02, 0.985, 0.09)
const FOV: float = 48.0
const HOVER: Vector3 = Vector3(0.125, 1.075, 0.065)
const ABOVE_TUB: Vector3 = Vector3(-0.2, 1.13, 0.1)
const IN_TUB: Vector3 = Vector3(-0.215, 1.0, 0.085)
const IN_DISH: Vector3 = Vector3(0.095, 0.99, 0.065)
const SCOOP_YAW_DEGREES: float = 58.0
const SCOOP_DIP_DEGREES: float = 30.0
const MOVE_SECONDS: float = 0.24
const SHAKE_SPEED: float = 38.0
const SHAKE_DISTANCE: float = 0.0035
const HEAP_RADIUS: float = 0.076
const HEAP_HEIGHT: float = 0.062
const HEAP_FULL_RATIO: float = 1.3
const SCOOP_HEAP: Vector3 = Vector3(0.03, 0.026, 0.044)
const LEFT_HAND_OFFSET: Vector3 = Vector3(0.0, 0.066, 0.0)
const DIGIT_COLOR: Color = Color(0.6, 1.0, 0.68)
const POWDER_SOUND: AudioStream = preload("res://audio/loop_powder.wav")

var powder_g: float = 0.0
var target_g: float = DEFAULT_POWDER_G
## Pulver, das gerade in der Schaufel liegt.
var scoop_g: float = 0.0
var phase: Phase = Phase.EMPTY
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _tilt: float = 0.0
var _tilt_level: float = TILT_DEFAULT
var _time: float = 0.0
var _scoop: Node3D
var _scoop_heap: MeshInstance3D
var _dish_heap: MeshInstance3D
var _grains: CPUParticles3D
var _display: Label3D


func _start() -> void:
	_rng.randomize()
	target_g = get_powder_g()
	view.focus(EYE, LOOK_AT, FOV)
	overlay.set_task(str(context.get(CONTEXT_STAGE_TEXT, "")), tr("BENCH_WEIGH_GOAL") % [roundi(target_g), tr(get_gypsum().display_name)])
	_build_tools()
	add_loop_sound(POWDER_SOUND)
	_update_hint()


func _build_tools() -> void:
	var accent: Color = get_gypsum().preview_color
	var powder: Color = accent.lerp(Color.WHITE, 0.35)
	var tub: Node3D = BenchProps.powder_tub(powder, accent)
	tub.position = TUB_POSITION
	stage.add_child(tub)
	var left: BenchHand = BenchHand.create(BenchHand.HandSide.LEFT, BenchProps.TUB_RADIUS)
	left.position = LEFT_HAND_OFFSET
	tub.add_child(left)
	var scale_model: Node3D = BenchProps.digital_scale()
	scale_model.position = SCALE_POSITION
	stage.add_child(scale_model)
	_display = BenchProps.make_label("", 64, 0.0005, DIGIT_COLOR)
	_display.transform = BenchProps.get_display_transform().translated_local(Vector3(0, 0, 0.0092))
	scale_model.add_child(_display)
	var dish: Node3D = BenchProps.dish()
	dish.position = Vector3(0, BenchProps.SCALE_PLATE_Y, -0.012)
	scale_model.add_child(dish)
	_dish_heap = BenchProps.heap(powder)
	_dish_heap.position.y = 0.008
	dish.add_child(_dish_heap)
	_scoop = Node3D.new()
	_scoop.position = HOVER
	stage.add_child(_scoop)
	_scoop.add_child(BenchProps.scoop())
	_scoop_heap = BenchProps.heap(powder)
	_scoop_heap.position = Vector3(0, 0.002, 0.052)
	_scoop.add_child(_scoop_heap)
	_grains = BenchProps.powder_particles(powder)
	_scoop.add_child(_grains)
	var right: BenchHand = BenchHand.create(BenchHand.HandSide.RIGHT, BenchProps.SCOOP_HANDLE_RADIUS)
	right.position = Vector3(0, 0.02, BenchProps.SCOOP_HANDLE_Z)
	right.rotation.x = PI * 0.5
	_scoop.add_child(right)
	_update_tools()


func drag(relative: Vector2) -> void:
	if _holding:
		_tilt_level = clampf(_tilt_level + relative.y * DRAG_SENSITIVITY, TILT_MIN, 1.0)


## [E]: je nach Lage schöpfen, rieseln lassen, Rest zurückgeben oder etwas
## aus der Schale zurücknehmen.
func _on_pressed() -> void:
	match phase:
		Phase.EMPTY:
			if is_over_target():
				_move_scoop([IN_DISH, HOVER, ABOVE_TUB, HOVER], remove_some)
			else:
				_move_scoop([ABOVE_TUB, IN_TUB, ABOVE_TUB, HOVER], load_scoop)
		Phase.LOADED:
			if is_over_target():
				_move_scoop([ABOVE_TUB, IN_TUB, ABOVE_TUB, HOVER], empty_scoop)


func is_over_target() -> bool:
	return powder_g > target_g + TOLERANCE_G


## Schaufel über die Punkte bewegen; `on_arrival` wirkt am tiefsten Punkt.
func _move_scoop(points: Array[Vector3], on_arrival: Callable) -> void:
	phase = Phase.MOVING
	_update_hint()
	var tween: Tween = _scoop.create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var is_arrived: bool = false
	for point: Vector3 in points:
		tween.tween_property(_scoop, "position", point, MOVE_SECONDS)
		if not is_arrived and point.y < HOVER.y:
			is_arrived = true
			tween.tween_callback(on_arrival)
	tween.tween_callback(_on_scoop_ready)


func _on_scoop_ready() -> void:
	phase = Phase.LOADED if scoop_g > 0.0 else Phase.EMPTY
	_tilt = 0.0
	_update_hint()


## Schaufel im Eimer füllen – wie voll sie wird, ist Zufall.
func load_scoop() -> void:
	scoop_g = target_g * _rng.randf_range(SCOOP_MIN_SHARE, SCOOP_MAX_SHARE)


func empty_scoop() -> void:
	scoop_g = 0.0


## Etwas aus der Schale zurück in den Eimer (nie mehr als nötig bis knapp unters Ziel).
func remove_some() -> void:
	var excess: float = powder_g - target_g
	add_powder(-minf(REMOVE_MAX_G, excess + _rng.randf_range(0.0, TOLERANCE_G * 2.0)))


func _process(delta: float) -> void:
	if _done:
		return
	_time += delta
	var is_pouring: bool = _holding and phase == Phase.LOADED and scoop_g > 0.0
	_tilt = move_toward(_tilt, _tilt_level if is_pouring else 0.0, TILT_SPEED * delta)
	if phase == Phase.LOADED:
		trickle(get_rate(_tilt) * delta)
		if scoop_g <= 0.0 and _tilt <= 0.0:
			phase = Phase.EMPTY
			_update_hint()
	_update_tools()


## Rieseltempo in g/s bei dieser Kippung (0–1).
func get_rate(tilt: float) -> float:
	var opening: float = clampf((tilt - POUR_START) / (1.0 - POUR_START), 0.0, 1.0)
	return MAX_RATE * target_g / REFERENCE_G * pow(opening, RATE_EXPONENT)


## Pulver aus der Schaufel in die Schale rieseln lassen.
func trickle(grams: float) -> void:
	var amount: float = minf(grams, scoop_g)
	scoop_g -= amount
	add_powder(amount)


func add_powder(grams: float) -> void:
	powder_g = maxf(powder_g + grams, 0.0)


func confirm() -> void:
	if phase != Phase.MOVING and powder_g > 0.0:
		done()


func done() -> void:
	_finish(MinigameRules.score_tolerance(powder_g, target_g, TOLERANCE_G, ZERO_AT_G))


func _on_released() -> void:
	_update_hint()


func _update_hint() -> void:
	match phase:
		Phase.MOVING:
			overlay.set_action(tr("BENCH_WEIGH_MOVING"))
		Phase.EMPTY:
			overlay.set_action(tr("BENCH_WEIGH_REMOVE") if is_over_target() else tr("BENCH_WEIGH_SCOOP"))
		Phase.LOADED:
			if is_over_target():
				overlay.set_action(tr("BENCH_WEIGH_RETURN"))
			else:
				overlay.set_action(tr("BENCH_WEIGH_TRICKLE"), _get_drag_hint())


func _update_tools() -> void:
	var is_flowing: bool = phase == Phase.LOADED and scoop_g > 0.0 and _tilt > POUR_START
	var angle: float = TILT_DEGREES * _tilt
	if phase == Phase.MOVING:
		angle = SCOOP_DIP_DEGREES * clampf((HOVER.y - _scoop.position.y) / (HOVER.y - IN_TUB.y), 0.0, 1.0)
	else:
		var shake: float = sin(_time * SHAKE_SPEED) * SHAKE_DISTANCE if is_flowing else 0.0
		_scoop.position = HOVER + Vector3(shake, absf(shake) * 0.5, 0.0)
	_scoop.rotation = Vector3(deg_to_rad(-angle), deg_to_rad(SCOOP_YAW_DEGREES), 0.0)
	_grains.emitting = is_flowing
	_grains.speed_scale = lerpf(0.8, 1.6, _tilt)
	var scoop_fill: float = pow(clampf(scoop_g / (target_g * SCOOP_MAX_SHARE), 0.0, 1.0), 1.0 / 3.0)
	_scoop_heap.visible = scoop_g > 0.0
	_scoop_heap.scale = (SCOOP_HEAP * scoop_fill).max(Vector3.ONE * 0.001)
	var dish_fill: float = pow(clampf(powder_g / (target_g * HEAP_FULL_RATIO), 0.0, 1.0), 1.0 / 3.0)
	_dish_heap.visible = powder_g > 0.0
	_dish_heap.scale = Vector3(HEAP_RADIUS * dish_fill, HEAP_HEIGHT * dish_fill, HEAP_RADIUS * dish_fill).max(Vector3.ONE * 0.001)
	_display.text = tr("MINIGAME_GRAMS") % TextFormat.decimal(powder_g)
	set_loop_playing(is_flowing)

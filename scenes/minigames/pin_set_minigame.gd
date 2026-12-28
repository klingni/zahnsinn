class_name PinSetMinigame
extends BenchMinigame
## Pins in die gebohrten Löcher der Sockelplatte setzen: Pin genau über das
## Loch halten und hineindrücken, bis er sitzt. Daneben gesetzt kostet Punkte.

enum Phase { FETCHING, AIMING, SEATED }

const PLATE_POSITION: Vector3 = Vector3(-0.03, BENCH_HEIGHT, 0.04)
const DISH_POSITION: Vector3 = Vector3(0.155, BENCH_HEIGHT, 0.0)
const EYE: Vector3 = Vector3(0.05, 1.24, 0.32)
const LOOK_AT: Vector3 = Vector3(0.012, 0.925, 0.05)
const FOV: float = 34.0
const DRAG_MOVE: float = 0.0002
## Startabstand vom Loch und größter Weg davon weg.
const START_DISTANCE_MIN: float = 0.012
const START_DISTANCE_MAX: float = 0.02
const REACH: float = 0.035
## So genau muss der Pin über dem Loch stehen.
const CATCH_RADIUS: float = 0.0024
const HOVER: float = 0.02
const LOWER_SPEED: float = 0.13
const SEAT_SPEED: float = 0.028
const FETCH_SECONDS: float = 0.42
const SEATED_SECONDS: float = 0.22
const END_SECONDS: float = 0.5
const GRIP_Y: float = 0.1
const HOLDER_DEGREES: Vector3 = Vector3(20.0, 0.0, -58.0)

var phase: Phase = Phase.FETCHING
var offset: Vector2 = Vector2.ZERO
var _holes: Array[Vector2] = []
var _scores: Array[float] = []
var _slips: int = 0
var _is_slipping: bool = false
## Höhe der Pinspitze über der Platte (negativ = im Loch).
var _tip: float = HOVER
var _phase_left: float = FETCH_SECONDS
var _fetch_from: Vector3
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _plate: Node3D
var _tool: Node3D
var _pin: MeshInstance3D
var _ring: MeshInstance3D


func _start() -> void:
	_rng.randomize()
	for i: int in SawModelRules.get_pin_positions().size():
		_holes.append(_get_hole(i))
	view.focus(EYE, LOOK_AT, FOV)
	_plate = Node3D.new()
	_plate.position = PLATE_POSITION
	stage.add_child(_plate)
	_plate.add_child(SawProps.plate(false))
	for point: Vector2 in _holes:
		var hole: MeshInstance3D = SawProps.hole()
		hole.position = SawProps.to_plate(point)
		_plate.add_child(hole)
	_ring = SawProps.target_ring()
	_plate.add_child(_ring)
	_plate.add_child(SawProps.plate_hand(BenchHand.HandSide.LEFT))
	var dish: MeshInstance3D = SawProps.pin_dish()
	dish.position = DISH_POSITION
	stage.add_child(dish)
	_tool = Node3D.new()
	stage.add_child(_tool)
	_pin = SawProps.pin()
	_tool.add_child(_pin)
	# Schräg gehalten, damit die Hand die Platte nicht verdeckt
	var holder: MeshInstance3D = SawProps.pin_holder()
	holder.position.y = SawProps.PIN_LENGTH
	holder.rotation_degrees = HOLDER_DEGREES
	_tool.add_child(holder)
	var right: BenchHand = BenchHand.create(BenchHand.HandSide.RIGHT, SawProps.DRILL_HANDLE_RADIUS)
	right.position.y = GRIP_Y
	holder.add_child(right)
	hide_confirm()
	_fetch()
	_update_hint()
	_update_tools()


## Loch aus dem Bohrschritt, ersatzweise die ideale Lage.
func _get_hole(index: int) -> Vector2:
	var drilled: Array = context.get(CONTEXT_PIN_HOLES, [])
	if index < drilled.size() and (drilled[index] as Vector2).is_finite():
		return drilled[index]
	return SawProps.get_plate_point(SawModelRules.get_pin_positions()[index])


## Nächsten Pin aus der Schale holen; die Hand kommt nie genau über dem Loch an.
func _fetch() -> void:
	phase = Phase.FETCHING
	_phase_left = FETCH_SECONDS
	_slips = 0
	_tip = HOVER
	_fetch_from = DISH_POSITION + Vector3(0.0, 0.05, 0.0)
	offset = Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf_range(START_DISTANCE_MIN, START_DISTANCE_MAX)


func get_set_count() -> int:
	return _scores.size()


func is_complete() -> bool:
	return _scores.size() == _holes.size()


func is_over_hole() -> bool:
	return offset.length() <= CATCH_RADIUS


func drag(relative: Vector2) -> void:
	if _input_enabled and phase == Phase.AIMING and _tip > 0.0:
		offset = (offset + relative * DRAG_MOVE).limit_length(REACH)


func _on_released() -> void:
	_is_slipping = false


func _process(delta: float) -> void:
	if _done:
		return
	match phase:
		Phase.FETCHING:
			_phase_left -= delta
			if _phase_left <= 0.0:
				phase = Phase.AIMING
		Phase.AIMING:
			_press_pin(delta)
		Phase.SEATED:
			_phase_left -= delta
			if _phase_left <= 0.0:
				if is_complete():
					_finish(MinigameData.combine_scores(_scores))
					return
				_fetch()
	_update_hint()
	_update_tools()


func _press_pin(delta: float) -> void:
	if not _holding or _is_slipping:
		# Einmal angesetzt bleibt der Pin im Loch stecken
		if _tip > 0.0:
			_tip = move_toward(_tip, HOVER, LOWER_SPEED * delta)
		return
	if _tip > 0.0:
		_tip = maxf(_tip - LOWER_SPEED * delta, 0.0)
		if _tip > 0.0:
			return
		if not is_over_hole():
			_slips += 1
			_is_slipping = true
			_tip = 0.0005
			EventBus.sound_requested.emit(&"click")
			return
		offset = Vector2.ZERO
	_tip -= SEAT_SPEED * delta
	if _tip <= -SawProps.PIN_SEAT:
		_seat()


func _seat() -> void:
	_tip = -SawProps.PIN_SEAT
	_scores.append(SawModelRules.score_pin(_slips))
	var fixed: MeshInstance3D = SawProps.pin()
	fixed.position = SawProps.to_plate(_holes[get_set_count() - 1], SawProps.PLATE_TOP - SawProps.PIN_SEAT)
	_plate.add_child(fixed)
	EventBus.sound_requested.emit(&"put_down")
	phase = Phase.SEATED
	_phase_left = END_SECONDS if is_complete() else SEATED_SECONDS


func _update_hint() -> void:
	overlay.set_task(str(context.get(CONTEXT_STAGE_TEXT, "")), tr("BENCH_PIN_GOAL") % [get_set_count(), _holes.size()])
	var move_key: String = "BENCH_PIN_MOVE_TOUCH" if Settings.is_touch_enabled() else "BENCH_PIN_MOVE_MOUSE"
	if is_complete():
		overlay.set_action(tr("BENCH_PIN_DONE"))
	elif _is_slipping:
		overlay.set_action(tr("BENCH_PIN_SLIP"), tr(move_key))
	else:
		overlay.set_action(tr("BENCH_PIN_PRESS"), tr(move_key))


func _update_tools() -> void:
	var index: int = mini(get_set_count(), _holes.size() - 1)
	if phase == Phase.SEATED:
		index = get_set_count() - 1
	_ring.visible = phase != Phase.SEATED
	_ring.position = SawProps.to_plate(_holes[index])
	_pin.visible = phase != Phase.SEATED
	var target: Vector3 = PLATE_POSITION + SawProps.to_plate(_holes[index] + offset, SawProps.PLATE_TOP + _tip)
	match phase:
		Phase.FETCHING:
			var weight: float = smoothstep(0.0, 1.0, 1.0 - _phase_left / FETCH_SECONDS)
			target = _fetch_from.lerp(target, weight)
		Phase.SEATED:
			# Halter zurückziehen, der Pin bleibt stehen
			target.y += (1.0 - _phase_left / SEATED_SECONDS) * HOVER if not is_complete() else HOVER
	_tool.position = target

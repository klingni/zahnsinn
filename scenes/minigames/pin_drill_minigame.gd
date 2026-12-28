class_name PinDrillMinigame
extends BenchMinigame
## Am Pinbohrgerät: Sockelplatte unter dem Lichtpunkt verschieben und je
## Segment zwei Löcher bohren. Auf der Platte liegt das Lichtbild der Abformung.
##
## TODO(fachlich): vereinfacht – gebohrt wird von oben, das Lichtbild zeigt den
## ganzen Zahnbogen auf einmal.

const DEVICE_POSITION: Vector3 = Vector3(0.0, BENCH_HEIGHT, 0.02)
const EYE: Vector3 = Vector3(0.1, 1.3, 0.31)
const LOOK_AT: Vector3 = Vector3(0.0, 0.962, 0.035)
const FOV: float = 35.0
## Plattenweg je Pixel Maus- oder Fingerbewegung (m).
const DRAG_MOVE: float = 0.0003
## So weit lässt sich die Platte verschieben (Punkt unter dem Bohrer).
const AIM_LIMIT: Vector2 = Vector2(0.075, 0.07)
const START_AIM: Vector2 = Vector2(0.0, 0.01)
const LOWER_SPEED: float = 0.16
const BORE_SPEED: float = 0.022
const RAISE_SPEED: float = 0.22
const END_SECONDS: float = 0.6
const DRILL_SOUND: AudioStream = preload("res://audio/loop_drill.wav")

## Punkt der Platte, der gerade unter dem Bohrer liegt.
var aim: Vector2 = START_AIM
## Gebohrte Löcher in Reihenfolge der Pinpositionen (`Vector2.INF` = fehlt noch).
var holes: Array[Vector2] = []
var _targets: Array[Vector2] = []
var _scores: Array[float] = []
## Höhe der Bohrerspitze über der Plattenoberseite (negativ = im Material).
var _tip: float = 0.0
## Loch, das gerade gebohrt wird (-1 = keins); danach erst loslassen.
var _current: int = -1
var _is_finished_hole: bool = false
var _end_left: float = END_SECONDS
var _plate: Node3D
var _spindle: Node3D
var _rings: Array[MeshInstance3D] = []
var _chips: CPUParticles3D


func _start() -> void:
	view.focus(EYE, LOOK_AT, FOV)
	var device: Node3D = SawProps.pin_drill()
	device.position = DEVICE_POSITION
	stage.add_child(device)
	_plate = Node3D.new()
	device.add_child(_plate)
	_plate.add_child(SawProps.plate(true))
	for t: float in SawModelRules.get_pin_positions():
		var point: Vector2 = SawProps.get_plate_point(t)
		_targets.append(point)
		holes.append(Vector2.INF)
		var ring: MeshInstance3D = SawProps.target_ring()
		ring.position = SawProps.to_plate(point)
		_plate.add_child(ring)
		_rings.append(ring)
	for side: BenchHand.HandSide in [BenchHand.HandSide.LEFT, BenchHand.HandSide.RIGHT]:
		_plate.add_child(SawProps.plate_hand(side))
	_spindle = SawProps.drill_spindle()
	device.add_child(_spindle)
	var laser: MeshInstance3D = SawProps.laser_dot()
	laser.position.y = SawProps.DRILL_TABLE_Y + SawProps.PLATE_TOP + 0.001
	device.add_child(laser)
	_chips = BenchProps.powder_particles(SawProps.PLATE_COLOR.lightened(0.3))
	_chips.position.y = SawProps.DRILL_TABLE_Y + SawProps.PLATE_TOP + 0.002
	_chips.direction = Vector3.UP
	_chips.spread = 60.0
	_chips.emission_box_extents = Vector3.ONE * 0.002
	device.add_child(_chips)
	add_loop_sound(DRILL_SOUND)
	hide_confirm()
	_tip = SawProps.DRILL_TIP_UP
	_update_hint()
	_update_tools()


## Platte schieben – nicht, solange der Bohrer darin steckt.
func drag(relative: Vector2) -> void:
	if not _input_enabled or _tip <= 0.0:
		return
	aim = (aim - relative * DRAG_MOVE).clamp(-AIM_LIMIT, AIM_LIMIT)


## Nächstes offenes Loch in Reichweite des Bohrers (-1 = keins).
func find_target() -> int:
	var best: int = -1
	var best_distance: float = SawModelRules.HOLE_REACH
	for i: int in _targets.size():
		var distance: float = aim.distance_to(_targets[i])
		if holes[i] == Vector2.INF and distance < best_distance:
			best = i
			best_distance = distance
	return best


func get_drilled_count() -> int:
	return _scores.size()


func is_complete() -> bool:
	return _scores.size() == _targets.size()


func _on_released() -> void:
	_is_finished_hole = false


func _process(delta: float) -> void:
	if _done:
		return
	if is_complete():
		_end_left -= delta
		if _end_left <= 0.0:
			_finish_drilling()
			return
	_move_spindle(delta)
	_update_hint()
	_update_tools()


func _move_spindle(delta: float) -> void:
	if not _holding or _is_finished_hole:
		_tip = move_toward(_tip, SawProps.DRILL_TIP_UP, RAISE_SPEED * delta)
		if _tip > 0.0:
			_current = -1
		return
	if _tip > 0.0:
		# Ohne passende Stelle bleibt der Bohrer über der Platte stehen
		_tip = maxf(_tip - LOWER_SPEED * delta, 0.0 if find_target() >= 0 else SawProps.DRILL_TIP_UP * 0.5)
		return
	if _current < 0:
		_current = find_target()
	_tip -= BORE_SPEED * delta
	if _tip <= -SawProps.PIN_SEAT:
		_complete_hole()


func _complete_hole() -> void:
	holes[_current] = aim
	_scores.append(SawModelRules.score_hole(aim.distance_to(_targets[_current])))
	_rings[_current].visible = false
	var hole: MeshInstance3D = SawProps.hole()
	hole.position = SawProps.to_plate(aim)
	_plate.add_child(hole)
	_is_finished_hole = true


func _finish_drilling() -> void:
	context[CONTEXT_PIN_HOLES] = holes
	_finish(MinigameData.combine_scores(_scores))


func _update_hint() -> void:
	overlay.set_task(str(context.get(CONTEXT_STAGE_TEXT, "")), tr("BENCH_DRILL_GOAL") % [get_drilled_count(), _targets.size()])
	var move_key: String = "BENCH_DRILL_MOVE_TOUCH" if Settings.is_touch_enabled() else "BENCH_DRILL_MOVE_MOUSE"
	if is_complete():
		overlay.set_action(tr("BENCH_DRILL_DONE"))
	elif _is_finished_hole:
		overlay.set_action(tr("BENCH_DRILL_RELEASE"), tr(move_key))
	elif find_target() < 0 and _tip > 0.0:
		overlay.set_action(tr("BENCH_DRILL_AIM"), tr(move_key))
	else:
		overlay.set_action(tr("BENCH_DRILL_PRESS"), tr(move_key))


func _update_tools() -> void:
	_plate.position = Vector3(-aim.x, SawProps.DRILL_TABLE_Y, -aim.y)
	_spindle.position.y = SawProps.DRILL_TABLE_Y + SawProps.PLATE_TOP + _tip
	var is_boring: bool = _holding and not _is_finished_hole and _tip <= 0.0
	_chips.emitting = is_boring
	if _holding and not _is_finished_hole:
		_spindle.rotation.y += 0.9
	set_loop_playing(_holding and not _is_finished_hole)

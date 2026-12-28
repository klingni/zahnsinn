class_name ExposeMarginMinigame
extends BenchMinigame
## Präparationsgrenze freilegen: Stumpf in der linken Hand drehen und mit dem
## Fräser den Gips unterhalb der Grenze wegnehmen, bis sie rundum frei liegt.
## Wer zu tief fräst, verletzt die Grenze. (Kein Anzeichnen, kein Stumpflack.)

const EXCESS_MIN_MM: float = 1.6
const EXCESS_MAX_MM: float = 6.0
const TURN_SPEED: float = 1.8
const DRAG_TURN: float = 0.007
const PRESS_SPEED: float = 8.0
const REST_GAP: float = 0.009
const DIE_POSITION: Vector3 = Vector3(-0.01, 1.105, 0.05)
const EYE: Vector3 = Vector3(0.0, 1.215, 0.285)
const LOOK_AT: Vector3 = Vector3(0.0, 1.097, 0.05)
const FOV: float = 28.0
## Hier berührt der Fräser den Stumpf (Bogenmaß um Y, von +X nach +Z).
const CONTACT_ANGLE: float = 0.5
const BUR_Y: float = -0.0085
const HANDPIECE_DEGREES: Vector3 = Vector3(24.0, 0.0, -62.0)
const LEFT_GRIP_RADIUS: float = 0.0175
const LEFT_GRIP_Y: float = -0.066
const HAND_SWING: float = 0.3
const SHAKE_DISTANCE: float = 0.0003
const DRILL_SOUND: AudioStream = preload("res://audio/loop_drill.wav")

var simulation: TrimSimulation
## Drehwinkel des Stumpfs; dieser Abschnitt liegt am Fräser.
var angle: float = 0.0
var _press: float = 0.0
var _die: Node3D
var _model: DieModel
var _left: BenchHand
var _handpiece: Node3D
var _dust: CPUParticles3D


func _start() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	simulation = TrimSimulation.create_random(rng, EXCESS_MIN_MM, EXCESS_MAX_MM)
	view.focus(EYE, LOOK_AT, FOV)
	var plaster: Color = get_gypsum().preview_color
	_die = Node3D.new()
	_die.position = DIE_POSITION
	stage.add_child(_die)
	_model = DieModel.create(plaster)
	_die.add_child(_model)
	_model.update(simulation)
	_left = BenchHand.create(BenchHand.HandSide.LEFT, LEFT_GRIP_RADIUS)
	_left.position.y = LEFT_GRIP_Y
	_die.add_child(_left)
	_handpiece = Node3D.new()
	_handpiece.rotation_degrees = HANDPIECE_DEGREES
	_die.add_child(_handpiece)
	_handpiece.add_child(SawProps.handpiece())
	var right: BenchHand = BenchHand.create(BenchHand.HandSide.RIGHT, SawProps.HANDPIECE_GRIP_RADIUS)
	right.position.y = SawProps.HANDPIECE_GRIP_Y
	_handpiece.add_child(right)
	_dust = BenchProps.powder_particles(plaster.lightened(0.2))
	_dust.direction = Vector3(0.3, -0.4, 1.0)
	_dust.spread = 40.0
	_dust.emission_box_extents = Vector3.ONE * 0.002
	_die.add_child(_dust)
	add_loop_sound(DRILL_SOUND)
	set_confirm("BENCH_CONFIRM", TOUCH_CONFIRM_KEY)
	_update_hint()
	_update_tools()


## Drehen geht immer, nicht nur beim Fräsen.
func drag(relative: Vector2) -> void:
	if _input_enabled:
		turn(relative.x * DRAG_TURN)


func turn(radians: float) -> void:
	angle = wrapf(angle + radians, 0.0, TAU)


func confirm() -> void:
	_finish(simulation.get_score())


func is_grinding() -> bool:
	return _press >= 1.0


## Anteil der Grenze, der frei liegt (0–1).
func get_exposed_share() -> float:
	var free: int = 0
	for excess: float in simulation.excess:
		if excess <= TrimSimulation.EXCESS_TOLERANCE:
			free += 1
	return float(free) / TrimSimulation.SEGMENTS


func is_damaged() -> bool:
	return simulation.damaged.has(true)


func _process(delta: float) -> void:
	if _done:
		return
	if _input_enabled:
		turn(Input.get_axis("move_left", "move_right") * TURN_SPEED * delta)
	_press = move_toward(_press, 1.0 if _holding else 0.0, PRESS_SPEED * delta)
	if is_grinding():
		simulation.grind(angle, delta)
		_model.update(simulation)
	_update_hint()
	_update_tools()


func _update_hint() -> void:
	overlay.set_task(str(context.get(CONTEXT_STAGE_TEXT, "")), tr("BENCH_MARGIN_GOAL") % (tr("MINIGAME_PERCENT") % roundi(get_exposed_share() * 100.0)))
	var turn_text: String = tr("BENCH_MARGIN_TURN_TOUCH") if Settings.is_touch_enabled() else tr("BENCH_MARGIN_TURN_MOUSE")
	if simulation.damaged[TrimSimulation.segment_at(angle)] and is_grinding():
		overlay.set_action(tr("BENCH_MARGIN_DAMAGE"), turn_text)
	elif get_exposed_share() >= 1.0:
		overlay.set_action(tr("BENCH_MARGIN_DONE"))
	else:
		overlay.set_action(tr("BENCH_MARGIN_PRESS"), turn_text)


func _update_tools() -> void:
	# Modellwinkel `angle` zeigt zum Fräser
	_model.rotation.y = angle - CONTACT_ANGLE
	_left.rotation.y = pingpong(angle, HAND_SWING * 2.0) - HAND_SWING
	var radius: float = DieModel.get_contact_radius(simulation, angle) + SawProps.BUR_RADIUS * 0.7 + REST_GAP * (1.0 - _press)
	var tip: Vector3 = Vector3(cos(CONTACT_ANGLE) * radius, BUR_Y + DieModel.get_margin_y(angle), sin(CONTACT_ANGLE) * radius)
	if is_grinding():
		tip += Vector3(randf_range(-SHAKE_DISTANCE, SHAKE_DISTANCE), randf_range(-SHAKE_DISTANCE, SHAKE_DISTANCE), 0.0)
	_handpiece.position = tip
	_dust.position = tip
	_dust.emitting = is_grinding()
	set_loop_playing(is_grinding())

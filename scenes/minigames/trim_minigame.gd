class_name TrimMinigame
extends BenchMinigame
## Modell am Nasstrimmer trimmen: mit beiden Händen drehen und an die Scheibe
## drücken, bis die Überstände bis zur grünen Linie weg sind – aber nicht über
## die rote Grenze hinaus (Zähne bzw. Umschlagfalte).

const TURN_SPEED: float = 1.8
## Drehung je Pixel Maus- oder Fingerbewegung (Bogenmaß).
const DRAG_TURN: float = 0.006
const EXCESS_MIN_MM: float = 0.5
const EXCESS_MAX_MM: float = 8.0
## Auflagetisch vor der Scheibe (wie im Stationsmodell). Getrimmt wird neben
## der Nabe, so bleibt die Schleifstelle sichtbar.
const TABLE_POSITION: Vector3 = Vector3(0.275, 0.972, 0.115)
const TABLE_TILT_DEGREES: float = 6.0
## Vorderseite der Scheibe, gemessen vom Auflagetisch.
const DISC_Z: float = -0.052
const REST_GAP: float = 0.011
const PRESS_SPEED: float = 7.0
const EYE: Vector3 = Vector3(0.262, 1.41, 0.31)
const LOOK_AT: Vector3 = Vector3(0.262, 0.965, 0.115)
const FOV: float = 44.0
const HAND_HEIGHT: float = 0.034
const HAND_GRIP_RADIUS: float = 0.066
const HAND_YAW_DEGREES: float = 46.0
## Die Hände gehen beim Drehen ein Stück mit und fassen dann nach.
const HAND_SWING: float = 0.28
const SHAKE_DISTANCE: float = 0.0006
const GRINDER_SOUND: AudioStream = preload("res://audio/loop_grinder.wav")

var simulation: TrimSimulation
## Drehwinkel des Modells (Bogenmaß); dieser Abschnitt liegt an der Scheibe.
var angle: float = 0.0
var _press: float = 0.0
var _table: Node3D
var _model: TrimModel
var _hands: Node3D
var _slurry: CPUParticles3D


func _start() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	simulation = TrimSimulation.create_random(rng, EXCESS_MIN_MM, EXCESS_MAX_MM)
	view.focus(EYE, LOOK_AT, FOV)
	_table = Node3D.new()
	_table.position = TABLE_POSITION
	_table.rotation.x = deg_to_rad(TABLE_TILT_DEGREES)
	stage.add_child(_table)
	var plaster: Color = get_gypsum().preview_color
	_model = TrimModel.create(plaster)
	_table.add_child(_model)
	_model.update(simulation)
	_hands = Node3D.new()
	_table.add_child(_hands)
	for side: BenchHand.HandSide in [BenchHand.HandSide.LEFT, BenchHand.HandSide.RIGHT]:
		var hand: BenchHand = BenchHand.create(side, HAND_GRIP_RADIUS)
		hand.position.y = HAND_HEIGHT
		hand.rotation.y = deg_to_rad(HAND_YAW_DEGREES) * (1.0 if side == BenchHand.HandSide.LEFT else -1.0)
		_hands.add_child(hand)
	_slurry = BenchProps.powder_particles(plaster.lightened(0.2))
	_slurry.position = Vector3(0.0, 0.012, DISC_Z + 0.004)
	_slurry.direction = Vector3(0.0, 0.7, 1.0)
	_slurry.spread = 40.0
	_slurry.initial_velocity_max = 0.45
	_table.add_child(_slurry)
	add_loop_sound(GRINDER_SOUND)
	overlay.set_task(str(context.get(CONTEXT_STAGE_TEXT, "")), tr("BENCH_TRIM_GOAL"))
	overlay.set_action(tr("BENCH_TRIM_PRESS"), tr("BENCH_TRIM_TURN_TOUCH") if Settings.is_touch_enabled() else tr("BENCH_TRIM_TURN_MOUSE"))
	_update_tools()


## Drehen geht immer, nicht nur beim Andrücken.
func drag(relative: Vector2) -> void:
	if _input_enabled:
		turn(relative.x * DRAG_TURN)


func turn(radians: float) -> void:
	angle = wrapf(angle + radians, 0.0, TAU)


func confirm() -> void:
	done()


func done() -> void:
	_finish(simulation.get_score())


func _process(delta: float) -> void:
	if _done:
		return
	if _input_enabled:
		turn(Input.get_axis("move_left", "move_right") * TURN_SPEED * delta)
	_press = move_toward(_press, 1.0 if _holding else 0.0, PRESS_SPEED * delta)
	if is_grinding():
		simulation.grind(angle, delta)
		_model.update(simulation)
	_update_tools()


## Liegt das Modell an der Scheibe an?
func is_grinding() -> bool:
	return _press >= 1.0


func _update_tools() -> void:
	var contact: float = TrimModel.get_contact_radius(simulation, angle)
	var center: Vector3 = Vector3(0.0, 0.0, DISC_Z + contact + REST_GAP * (1.0 - _press))
	if is_grinding():
		center.x += randf_range(-SHAKE_DISTANCE, SHAKE_DISTANCE)
	_model.position = center
	# Modellwinkel `angle` zeigt nach −Z zur Scheibe
	_model.rotation.y = angle + PI * 0.5
	_hands.position = center
	_hands.rotation.y = pingpong(angle, HAND_SWING * 2.0) - HAND_SWING
	_slurry.emitting = is_grinding()
	set_loop_playing(is_grinding())

class_name PlasterMixMinigame
extends BenchMinigame
## Wasser abmessen: am Gipsplatz mit der Kanne in den Messzylinder gießen und
## die Menge an der Skala ablesen. Der rote Ring sitzt auf der Sollmenge nach
## Herstellerangabe. Je stärker die Kanne kippt, desto schneller läuft es.

## Toleranz und Nullpunkt relativ zur Wassermenge (bei 21 ml: ±0,8 ml, 0 ab 4,6 ml).
const TOLERANCE_RATIO: float = 0.04
const ZERO_RATIO: float = 0.22
## Messzylinder in ml; genommen wird der kleinste, der reichlich Platz lässt.
const CYLINDER_SIZES: Array[float] = [50.0, 100.0, 250.0]
const MAX_FILL_RATIO: float = 0.7
## Durchfluss in ml/s bei ganz gekippter Kanne und 21 ml Zielmenge.
const REFERENCE_ML: float = 21.0
const MAX_FLOW: float = 9.0
const FLOW_EXPONENT: float = 1.6
## Ab dieser Kippung (0–1) läuft Wasser aus dem Ausguss.
const POUR_START: float = 0.25
const TILT_MIN: float = 0.36
const TILT_DEFAULT: float = 0.55
const TILT_SPEED: float = 3.5
const TILT_DEGREES: float = 64.0

const CYLINDER_POSITION: Vector3 = Vector3(-0.02, BENCH_HEIGHT, 0.12)
## Ausguss über dem Messzylinder.
const SPOUT_OFFSET: Vector3 = Vector3(0.012, 0.35, 0.0)
const REST_OFFSET: Vector3 = Vector3(0.075, 0.0, 0.03)
const LEFT_HAND_Y: float = 0.052
const EYE: Vector3 = Vector3(0.05, 1.23, 0.95)
const LOOK_AT: Vector3 = Vector3(0.05, 1.09, 0.12)
const FOV: float = 47.0
const WATER_RADIUS: float = BenchProps.CYLINDER_RADIUS - 0.003
const STREAM_RADIUS: float = 0.0042
const WATER_SOUND: AudioStream = preload("res://audio/loop_water.wav")

var water_ml: float = 0.0
var target_ml: float = REFERENCE_ML
## Fassungsvermögen des Messzylinders.
var max_ml: float = CYLINDER_SIZES[0]
var _tilt: float = 0.0
var _tilt_level: float = TILT_DEFAULT
var _pitcher: Node3D
var _water: MeshInstance3D
var _stream: MeshInstance3D


func _start() -> void:
	var gypsum: GypsumData = get_gypsum()
	target_ml = gypsum.water_ml_per_100g * get_powder_g() / 100.0
	max_ml = get_cylinder_size(target_ml)
	view.focus(EYE, LOOK_AT, FOV)
	overlay.set_task(str(context.get(CONTEXT_STAGE_TEXT, "")), tr("BENCH_WATER_GOAL") % [
		TextFormat.decimal(target_ml), roundi(get_powder_g()), tr(gypsum.display_name),
	])
	overlay.set_action(tr("BENCH_WATER_POUR"), _get_drag_hint())
	_build_tools()
	add_loop_sound(WATER_SOUND)


static func get_cylinder_size(ml: float) -> float:
	for capacity: float in CYLINDER_SIZES:
		if ml <= capacity * MAX_FILL_RATIO:
			return capacity
	return CYLINDER_SIZES[-1]


func _build_tools() -> void:
	var cylinder: Node3D = BenchProps.measuring_cylinder(max_ml, target_ml)
	cylinder.position = CYLINDER_POSITION
	stage.add_child(cylinder)
	_water = BenchProps.unit_column(WATER_RADIUS, BenchProps.WATER)
	_water.position.y = BenchProps.SCALE_ZERO_Y
	cylinder.add_child(_water)
	_stream = BenchProps.unit_column(STREAM_RADIUS, BenchProps.WATER)
	_stream.position = Vector3(SPOUT_OFFSET.x - STREAM_RADIUS, 0.0, 0.0)
	cylinder.add_child(_stream)
	var left: BenchHand = BenchHand.create(BenchHand.HandSide.LEFT, BenchProps.CYLINDER_RADIUS + 0.002)
	left.position.y = LEFT_HAND_Y
	cylinder.add_child(left)
	_pitcher = Node3D.new()
	stage.add_child(_pitcher)
	_pitcher.add_child(BenchProps.pitcher())
	var right: BenchHand = BenchHand.create(BenchHand.HandSide.RIGHT, BenchProps.PITCHER_HANDLE_RADIUS)
	right.position = BenchProps.PITCHER_HANDLE
	_pitcher.add_child(right)
	_update_tools()


func drag(relative: Vector2) -> void:
	if _holding:
		_tilt_level = clampf(_tilt_level + relative.y * DRAG_SENSITIVITY, TILT_MIN, 1.0)


func _process(delta: float) -> void:
	if _done:
		return
	_tilt = move_toward(_tilt, _tilt_level if _holding else 0.0, TILT_SPEED * delta)
	pour(get_flow(_tilt) * delta)
	_update_tools()
	if water_ml >= max_ml:
		mix()


## Durchfluss in ml/s bei dieser Kippung (0–1).
func get_flow(tilt: float) -> float:
	var opening: float = clampf((tilt - POUR_START) / (1.0 - POUR_START), 0.0, 1.0)
	return MAX_FLOW * target_ml / REFERENCE_ML * pow(opening, FLOW_EXPONENT)


func _update_tools() -> void:
	var is_flowing: bool = _tilt > POUR_START
	var lift: float = 1.0 - smoothstep(0.0, POUR_START, _tilt)
	_pitcher.position = CYLINDER_POSITION + SPOUT_OFFSET + REST_OFFSET * lift
	_pitcher.rotation.z = deg_to_rad(TILT_DEGREES) * _tilt
	var level: float = BenchProps.get_scale_y(water_ml, max_ml)
	_water.visible = water_ml > 0.0
	_water.scale.y = maxf(level - BenchProps.SCALE_ZERO_Y, 0.001)
	_stream.visible = is_flowing
	_stream.position.y = level
	_stream.scale.y = maxf(SPOUT_OFFSET.y - level, 0.001)
	set_loop_playing(is_flowing)


## Wasser zugeben (auch von Tests aufrufbar).
func pour(ml: float) -> void:
	water_ml = minf(water_ml + ml, max_ml)


func confirm() -> void:
	if water_ml > 0.0:
		mix()


## Fertig: bewerten.
func mix() -> void:
	_finish(MinigameRules.score_tolerance(water_ml, target_ml, target_ml * TOLERANCE_RATIO, target_ml * ZERO_RATIO))

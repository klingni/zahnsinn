class_name SawMinigame
extends BenchMinigame
## Segmente sägen: Säge im Zahnzwischenraum neben dem Stumpf ansetzen und bis
## zur Sockelplatte sägen – nicht in den Stumpf und nicht in die Platte.

enum Phase { AIMING, SAWING, TURNING, LIFTING }

const BLOCK_POSITION: Vector3 = Vector3(0.0, BENCH_HEIGHT, -0.02)
## Hier liegt immer die Schnittstelle, das Modell wird passend gedreht.
const CUT_POSITION: Vector3 = Vector3(0.0, BENCH_HEIGHT + 0.05, 0.045)
const EYE: Vector3 = Vector3(0.095, 1.17, 0.265)
const LOOK_AT: Vector3 = Vector3(0.012, 0.972, 0.045)
const FOV: float = 34.0
const DRAG_AIM: float = 0.00006
const AIM_LIMIT: float = 0.0085
const START_OFFSET_MIN: float = 0.004
const START_OFFSET_MAX: float = 0.0075
## Säge schwebt vor dem Ansetzen über den Zähnen.
const HOVER: float = 0.021
const SAW_SPEED: float = 0.0045
## Kräftiges Hin und Her mit Maus oder Finger sägt bis zu so viel schneller.
const PACE_BOOST: float = 2.0
const PACE_PER_PIXEL: float = 0.0035
const PACE_DECAY: float = 2.2
const STROKE_SPEED: float = 11.0
const STROKE_LENGTH: float = 0.026
## Von oben bis zur Platte.
const FULL_DEPTH: float = SawModel.STONE_HEIGHT
## Tiefer geht es nicht, sonst wäre die Platte durch.
const MAX_OVERCUT: float = 0.0095
const TURN_SECONDS: float = 0.7
const LIFT_SECONDS: float = 1.1
const LEFT_HAND_POSITION: Vector3 = Vector3(-0.062, 0.03, -0.03)
const SAW_SOUND: AudioStream = preload("res://audio/loop_saw.wav")

var phase: Phase = Phase.AIMING
var cut_index: int = 0
## Seitlicher Versatz der Säge zur Mitte des Zwischenraums (m).
var offset: float = 0.0
## Schnitttiefe ab Oberkante des Gipssockels (m).
var depth: float = 0.0
var _pace: float = 0.0
var _stroke: float = 0.0
var _phase_left: float = 0.0
var _scores: Array[float] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _from: Transform3D
var _to: Transform3D
var _model: SawModel
var _saw: Node3D
var _dust: CPUParticles3D
var _guide: MeshInstance3D


func _start() -> void:
	_rng.randomize()
	view.focus(EYE, LOOK_AT, FOV)
	var block: MeshInstance3D = SawProps.saw_block()
	block.position = BLOCK_POSITION
	stage.add_child(block)
	var plaster: Color = get_gypsum().preview_color
	_model = SawModel.create(plaster)
	stage.add_child(_model)
	_model.transform = SawModel.get_cut_transform(SawModelRules.get_cuts()[0], CUT_POSITION)
	var left: BenchHand = BenchHand.create(BenchHand.HandSide.LEFT, 0.03)
	left.position = CUT_POSITION + LEFT_HAND_POSITION
	stage.add_child(left)
	_saw = Node3D.new()
	stage.add_child(_saw)
	_saw.add_child(SawProps.bow_saw())
	var right: BenchHand = BenchHand.create(BenchHand.HandSide.RIGHT, SawProps.SAW_GRIP_RADIUS)
	right.position = Vector3(0.0, 0.006, SawProps.SAW_GRIP_Z)
	right.rotation.x = PI * 0.5
	_saw.add_child(right)
	_dust = BenchProps.powder_particles(plaster.lightened(0.2))
	_dust.position = CUT_POSITION + Vector3(0.0, SawModel.STONE_TOP, SawModel.STONE_HALF)
	_dust.direction = Vector3(0.0, 0.3, 1.0)
	_dust.spread = 35.0
	_dust.emission_box_extents = Vector3(0.001, 0.002, 0.002)
	stage.add_child(_dust)
	_guide = SawProps.cut_guide(SawModel.STONE_HEIGHT, SawModel.STONE_HALF + 0.0006)
	stage.add_child(_guide)
	add_loop_sound(SAW_SOUND)
	_place_saw()
	set_confirm("BENCH_CONFIRM_CUT", "TOUCH_CUT_DONE")
	_update_hint()
	_update_tools()


## Säge nie genau richtig ansetzen – der Spieler muss die Mitte suchen.
func _place_saw() -> void:
	phase = Phase.AIMING
	depth = 0.0
	offset = _rng.randf_range(START_OFFSET_MIN, START_OFFSET_MAX) * (1.0 if _rng.randf() < 0.5 else -1.0)


func drag(relative: Vector2) -> void:
	if not _input_enabled:
		return
	if phase == Phase.AIMING:
		offset = clampf(offset + relative.x * DRAG_AIM, -AIM_LIMIT, AIM_LIMIT)
	elif phase == Phase.SAWING and _holding:
		_pace = minf(_pace + absf(relative.y) * PACE_PER_PIXEL, 1.0)


func _on_pressed() -> void:
	if phase == Phase.AIMING:
		phase = Phase.SAWING


## [F]: Dieser Schnitt ist fertig.
func confirm() -> void:
	if phase != Phase.SAWING or depth <= 0.0:
		return
	_scores.append(get_cut_score())
	set_holding(false)
	cut_index += 1
	if cut_index < SawModelRules.get_cuts().size():
		phase = Phase.TURNING
		_phase_left = TURN_SECONDS
		_from = _model.transform
		_to = SawModel.get_cut_transform(SawModelRules.get_cuts()[cut_index], CUT_POSITION)
	else:
		phase = Phase.LIFTING
		_phase_left = LIFT_SECONDS
		_model.lift_die(LIFT_SECONDS * 0.7)


## Versatz in Richtung Stumpf (der liegt beim ersten Schnitt links, beim zweiten rechts).
func get_offset_toward_die() -> float:
	return -offset if cut_index == 0 else offset


func get_cut_score() -> float:
	return SawModelRules.score_cut(get_offset_toward_die(), FULL_DEPTH - depth)


func is_at_plate() -> bool:
	return depth >= FULL_DEPTH


func _process(delta: float) -> void:
	if _done:
		return
	_pace = move_toward(_pace, 0.0, PACE_DECAY * delta)
	match phase:
		Phase.SAWING:
			if _holding:
				var speed: float = 1.0 + _pace * PACE_BOOST
				_stroke += STROKE_SPEED * speed * 0.6 * delta
				depth = minf(depth + SAW_SPEED * speed * delta, FULL_DEPTH + MAX_OVERCUT)
				_model.set_kerf(cut_index, offset, depth)
		Phase.TURNING:
			_phase_left -= delta
			_model.transform = _from.interpolate_with(_to, smoothstep(0.0, 1.0, 1.0 - maxf(_phase_left, 0.0) / TURN_SECONDS))
			if _phase_left <= 0.0:
				_place_saw()
		Phase.LIFTING:
			_phase_left -= delta
			if _phase_left <= 0.0:
				_finish(MinigameData.combine_scores(_scores))
				return
	_update_hint()
	_update_tools()


func _update_hint() -> void:
	var count: int = SawModelRules.get_cuts().size()
	overlay.set_task(str(context.get(CONTEXT_STAGE_TEXT, "")), tr("BENCH_SAW_GOAL") % [mini(cut_index + 1, count), count])
	match phase:
		Phase.AIMING:
			overlay.set_action(tr("BENCH_SAW_START"), tr("BENCH_SAW_AIM_TOUCH") if Settings.is_touch_enabled() else tr("BENCH_SAW_AIM_MOUSE"))
		Phase.SAWING when is_at_plate():
			overlay.set_action(tr("BENCH_SAW_PLATE"))
		Phase.SAWING:
			overlay.set_action(tr("BENCH_SAW_CUT"), tr("BENCH_SAW_PACE_TOUCH") if Settings.is_touch_enabled() else tr("BENCH_SAW_PACE_MOUSE"))
		Phase.TURNING:
			overlay.set_action(tr("BENCH_SAW_TURN"))
		Phase.LIFTING:
			overlay.set_action(tr("BENCH_SAW_LIFT"))


func _update_tools() -> void:
	var is_sawing: bool = phase == Phase.SAWING and _holding
	var height: float = HOVER if phase != Phase.SAWING else -depth
	var target: Vector3 = CUT_POSITION + Vector3(offset, SawModel.STONE_TOP + height, sin(_stroke) * STROKE_LENGTH)
	if phase == Phase.TURNING or phase == Phase.LIFTING:
		target += Vector3(0.1, 0.05, 0.03)
	_saw.position = target if is_sawing else _saw.position.lerp(target, 0.25)
	_guide.visible = phase == Phase.AIMING
	_guide.position = CUT_POSITION + Vector3(offset, SawModel.STONE_TOP + 0.0004, 0.0)
	_dust.emitting = is_sawing
	_dust.position = CUT_POSITION + Vector3(offset, SawModel.STONE_TOP - minf(depth, FULL_DEPTH), SawModel.STONE_HALF)
	PlasterProps.tint_particles(_dust, SawProps.PLATE_COLOR if is_at_plate() else get_gypsum().preview_color.lightened(0.2))
	set_loop_playing(is_sawing)

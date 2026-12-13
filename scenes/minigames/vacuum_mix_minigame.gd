class_name VacuumMixMinigame
extends Minigame
## Im Vakuum anrühren: erst von Hand vorspateln, bis das Pulver ganz benetzt ist,
## dann Deckel drauf, Vakuum ziehen und rühren lassen – und im empfohlenen
## Zeitfenster stoppen. Die Geräteuhr läuft schneller als die echte Zeit.

enum Phase { SPATULA, MIXING }

## Spatelstriche, bis das Pulver ganz benetzt ist.
const SPATULA_STROKES: int = 6
## Nicht benetztes Pulver gibt Klumpen: mindestens dieser Anteil der Punkte bleibt.
const DRY_MIN_FACTOR: float = 0.5
## Gerätesekunden pro echter Sekunde.
const DEVICE_SPEED: float = 5.0
## So viele Gerätesekunden dauert es, bis das volle Vakuum anliegt.
const VACUUM_BUILD_SECONDS: float = 6.0
## Außerhalb des empfohlenen Bereichs: 0 Punkte nach so vielen Sekunden.
const ZERO_AFTER_SECONDS: float = 20.0
const MAX_DEVICE_SECONDS: float = 90.0
const CANVAS_SIZE: Vector2 = Vector2(200, 230)
const BOWL_COLOR: Color = Color(0.85, 0.87, 0.9)
const MIX_COLOR: Color = Color(0.9, 0.86, 0.75)
const POWDER_COLOR: Color = Color(0.97, 0.95, 0.9)
const GAUGE_COLOR: Color = Color(0.2, 0.22, 0.25)
const NEEDLE_COLOR: Color = Color(0.95, 0.3, 0.25)
const GOOD_COLOR: Color = Color(0.3, 0.85, 0.4)
## Zeigerstellung ohne und mit vollem Vakuum (Bogenmaß, 0 = rechts, y nach unten).
const GAUGE_ZERO_ANGLE: float = PI * 0.75
const GAUGE_FULL_ANGLE: float = PI * 1.85

var phase: Phase = Phase.SPATULA
var strokes: int = 0
var device_seconds: float = 0.0
var _canvas: Control
var _spatula_button: Button
var _start_button: Button
var _timer_label: Label


func _start() -> void:
	var gypsum: GypsumData = get_gypsum()
	var row: HBoxContainer = MinigameUi.row(self)
	_canvas = MinigameUi.canvas(row, CANVAS_SIZE, _draw_mixer)
	var side: VBoxContainer = MinigameUi.side(row)
	MinigameUi.text(side, tr("MINIGAME_VACUUM_RECIPE") % [
		tr(gypsum.display_name), roundi(gypsum.mix_seconds_min), roundi(gypsum.mix_seconds_max),
	])
	_timer_label = MinigameUi.big_text(side)
	_spatula_button = MinigameUi.button(side, "", spatula_stroke)
	_start_button = MinigameUi.button(side, tr("MINIGAME_VACUUM_START"), toggle_mixing)
	_update_labels()


func _process(delta: float) -> void:
	if _done:
		return
	if Input.is_action_just_pressed("interact"):
		if phase == Phase.SPATULA and strokes < SPATULA_STROKES:
			spatula_stroke()
		else:
			toggle_mixing()
	if phase == Phase.MIXING:
		device_seconds += delta * DEVICE_SPEED
		if device_seconds >= MAX_DEVICE_SECONDS:
			stop()
	_update_labels()
	_canvas.queue_redraw()


func spatula_stroke() -> void:
	if phase == Phase.SPATULA:
		strokes = mini(strokes + 1, SPATULA_STROKES)


func toggle_mixing() -> void:
	if phase == Phase.SPATULA:
		phase = Phase.MIXING
	else:
		stop()


func stop() -> void:
	_finish(get_score())


func get_score() -> float:
	var gypsum: GypsumData = get_gypsum()
	var timing: float = MinigameRules.score_range(
		device_seconds, gypsum.mix_seconds_min, gypsum.mix_seconds_max, ZERO_AFTER_SECONDS
	)
	var wetted: float = float(strokes) / SPATULA_STROKES
	return timing * lerpf(DRY_MIN_FACTOR, 1.0, wetted)


func _update_labels() -> void:
	_timer_label.text = tr("MINIGAME_VACUUM_TIMER") % floori(device_seconds)
	_spatula_button.text = tr("MINIGAME_VACUUM_SPATULA") % [strokes, SPATULA_STROKES]
	_spatula_button.disabled = phase != Phase.SPATULA or strokes >= SPATULA_STROKES
	_start_button.text = tr("MINIGAME_VACUUM_STOP") if phase == Phase.MIXING else tr("MINIGAME_VACUUM_START")


func _draw_mixer() -> void:
	var w: float = CANVAS_SIZE.x
	var bowl: Rect2 = Rect2(w * 0.5 - 55, 110, 110, 90)
	# Inhalt: Pulver wird beim Spateln zu Brei
	var wetted: float = float(strokes) / SPATULA_STROKES
	_canvas.draw_rect(Rect2(bowl.position.x + 6, bowl.position.y + 30, bowl.size.x - 12, bowl.size.y - 34),
		POWDER_COLOR.lerp(MIX_COLOR, wetted))
	_canvas.draw_polyline(PackedVector2Array([
		bowl.position, Vector2(bowl.position.x + 8, bowl.end.y), Vector2(bowl.end.x - 8, bowl.end.y),
		Vector2(bowl.end.x, bowl.position.y),
	]), BOWL_COLOR, 4.0)
	if phase == Phase.MIXING:
		# Deckel mit Rührwerk
		_canvas.draw_rect(Rect2(bowl.position.x - 6, bowl.position.y - 12, bowl.size.x + 12, 12), BOWL_COLOR)
		var spin: float = device_seconds * 2.0
		var hub: Vector2 = bowl.get_center() + Vector2(0, 10)
		_canvas.draw_line(hub + Vector2(cos(spin), sin(spin) * 0.3) * 35.0,
			hub - Vector2(cos(spin), sin(spin) * 0.3) * 35.0, GAUGE_COLOR, 4.0)
	# Vakuum-Manometer
	var gauge_center: Vector2 = Vector2(w * 0.5, 55)
	_canvas.draw_circle(gauge_center, 40.0, GAUGE_COLOR)
	# Skala von links unten (kein Vakuum) über oben nach rechts (volles Vakuum)
	_canvas.draw_arc(gauge_center, 34.0, GAUGE_FULL_ANGLE - 0.35, GAUGE_FULL_ANGLE + 0.05, 12, GOOD_COLOR, 6.0)
	var vacuum: float = clampf(device_seconds / VACUUM_BUILD_SECONDS, 0.0, 1.0) if phase == Phase.MIXING else 0.0
	var needle_angle: float = lerpf(GAUGE_ZERO_ANGLE, GAUGE_FULL_ANGLE, vacuum)
	_canvas.draw_line(gauge_center, gauge_center + Vector2(cos(needle_angle), sin(needle_angle)) * 32.0,
		NEEDLE_COLOR, 3.0)

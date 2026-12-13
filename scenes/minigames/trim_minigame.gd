class_name TrimMinigame
extends Minigame
## Modell am Nasstrimmer trimmen: Modell drehen und an die Scheibe drücken, bis
## die Überstände bis zur grünen Linie weg sind – aber nicht über die rote
## Grenze hinaus (Zähne bzw. Umschlagfalte).

const TURN_SPEED: float = 1.8
const TIME_LIMIT: float = 15.0
const EXCESS_MIN_MM: float = 0.5
const EXCESS_MAX_MM: float = 8.0
## Darstellung: Halbachsen der Sollkontur und Pixel pro Millimeter.
const RADIUS_X: float = 80.0
const RADIUS_Y: float = 62.0
const PX_PER_MM: float = 5.0
const CANVAS_SIZE: Vector2 = Vector2(270, 220)
const PLASTER_COLOR: Color = Color(0.93, 0.9, 0.82)
const TOOTH_COLOR: Color = Color(1, 1, 0.97)
const TARGET_COLOR: Color = Color(0.3, 0.85, 0.4)
const LIMIT_COLOR: Color = Color(0.95, 0.3, 0.25)
const DISC_COLOR: Color = Color(0.55, 0.58, 0.62)
const TEETH: int = 14
## Zahnbogen nur vorne (Hufeisen): von diesem Winkel bis zu seinem Gegenstück.
const ARCH_START: float = PI * 0.3

var simulation: TrimSimulation
## Drehwinkel des Modells (Bogenmaß); dieser Abschnitt liegt an der Scheibe.
var angle: float = 0.0
var _pressing: bool = false
var _turn: float = 0.0
var _time_left: float = TIME_LIMIT
var _canvas: Control
var _time_label: Label


func _start() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	simulation = TrimSimulation.create_random(rng, EXCESS_MIN_MM, EXCESS_MAX_MM)
	var row: HBoxContainer = MinigameUi.row(self)
	_canvas = MinigameUi.canvas(row, CANVAS_SIZE, _draw_model)
	var side: VBoxContainer = MinigameUi.side(row)
	_time_label = MinigameUi.text(side, "")
	var turn_row: HBoxContainer = HBoxContainer.new()
	side.add_child(turn_row)
	_hold(MinigameUi.button(turn_row, tr("MINIGAME_TRIM_LEFT"), Callable()), func(down: bool) -> void:
		_turn = -1.0 if down else 0.0)
	_hold(MinigameUi.button(turn_row, tr("MINIGAME_TRIM_RIGHT"), Callable()), func(down: bool) -> void:
		_turn = 1.0 if down else 0.0)
	var press: Button = MinigameUi.button(side, tr("MINIGAME_TRIM_PRESS"), Callable())
	press.custom_minimum_size.y = 56.0
	_hold(press, func(down: bool) -> void: _pressing = down)
	MinigameUi.button(side, tr("MINIGAME_DONE"), done)
	_update_labels()


func _hold(button: Button, on_change: Callable) -> void:
	button.button_down.connect(on_change.bind(true))
	button.button_up.connect(on_change.bind(false))


func _process(delta: float) -> void:
	if _done:
		return
	_time_left -= delta
	var turn: float = _turn + Input.get_axis("move_left", "move_right")
	angle = wrapf(angle + clampf(turn, -1.0, 1.0) * TURN_SPEED * delta, 0.0, TAU)
	if _pressing or Input.is_action_pressed("interact"):
		simulation.grind(angle, delta)
	if _time_left <= 0.0:
		done()
	_update_labels()
	_canvas.queue_redraw()


func done() -> void:
	_finish(simulation.get_score())


func _update_labels() -> void:
	_time_label.text = tr("MINIGAME_TIME_LEFT") % maxi(ceili(_time_left), 0)


## Sollkontur (Ellipse) im Modellwinkel `phi`.
static func _base_radius(phi: float) -> float:
	return RADIUS_X * RADIUS_Y / sqrt(pow(RADIUS_Y * cos(phi), 2.0) + pow(RADIUS_X * sin(phi), 2.0))


## Punkt auf dem Bildschirm für Modellwinkel `phi` und Radius `radius`
## (das Modell ist so gedreht, dass Winkel `angle` rechts an der Scheibe liegt).
func _point(center: Vector2, phi: float, radius: float) -> Vector2:
	var screen_angle: float = phi - angle
	return center + Vector2(cos(screen_angle), sin(screen_angle)) * radius


func _draw_model() -> void:
	var center: Vector2 = Vector2(CANVAS_SIZE.x * 0.42, CANVAS_SIZE.y * 0.5)
	var segments: int = TrimSimulation.SEGMENTS
	var outline: PackedVector2Array = PackedVector2Array()
	var target: PackedVector2Array = PackedVector2Array()
	var limit: PackedVector2Array = PackedVector2Array()
	for i: int in segments + 1:
		var index: int = i % segments
		var phi: float = TAU * index / segments
		var base: float = _base_radius(phi)
		outline.append(_point(center, phi, base + simulation.excess[index] * PX_PER_MM))
		target.append(_point(center, phi, base))
		limit.append(_point(center, phi, base - TrimSimulation.LIMIT_DEPTH * PX_PER_MM))
	_canvas.draw_colored_polygon(outline, PLASTER_COLOR)
	_canvas.draw_polyline(target, TARGET_COLOR, 2.0)
	_canvas.draw_polyline(limit, LIMIT_COLOR, 1.5)
	for i: int in segments:
		if simulation.damaged[i]:
			_canvas.draw_circle(outline[i], 4.0, LIMIT_COLOR)
	# Zahnbogen (Hufeisen, offen nach hinten)
	for t: int in TEETH:
		var phi: float = lerpf(ARCH_START, TAU - ARCH_START, float(t) / (TEETH - 1)) + PI
		_canvas.draw_circle(_point(center, phi, _base_radius(phi) - 18.0), 7.0, TOOTH_COLOR)
	# Trimmerscheibe rechts
	var contact: float = _base_radius(angle) + simulation.excess[TrimSimulation.segment_at(angle)] * PX_PER_MM
	var gap: float = 0.0 if _pressing or Input.is_action_pressed("interact") else 8.0
	_canvas.draw_rect(Rect2(center.x + contact + gap, center.y - 60.0, 14.0, 120.0), DISC_COLOR)

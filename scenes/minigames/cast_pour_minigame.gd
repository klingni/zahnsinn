class_name CastPourMinigame
extends Minigame
## Auf dem Rüttler ausgießen: Gips von einer Seite in die Abformung laufen
## lassen. Zu schnell nachgießen schließt Luft ein; die Rüttelstärke bestimmt,
## wie schnell der Gips fließt. Eine Blase im Stumpf macht das Modell unbrauchbar.

const CAVITY_COUNT: int = 5
const DIE_INDEX: int = 2
## Gießgeschwindigkeit (Einheiten/s): Start plus Beschleunigung beim Halten.
const BASE_RATE: float = 5.0
const RATE_ACCELERATION: float = 4.0
## Verarbeitungszeit (echte Sekunden), danach zieht der Gips an.
const TIME_LIMIT: float = 15.0
const CANVAS_SIZE: Vector2 = Vector2(260, 200)
const IMPRESSION_COLOR: Color = Color(0.45, 0.7, 0.55)
const PLASTER_COLOR: Color = Color(0.93, 0.85, 0.6)
const BUBBLE_COLOR: Color = Color(0.95, 0.3, 0.25)
const AIR_COLOR: Color = Color(1, 1, 1, 0.6)
const CAVITY_WIDTH: float = 38.0
const CAVITY_DEPTH: float = 70.0
const DIE_WIDTH: float = 26.0
const DIE_DEPTH: float = 100.0
const TOP: float = 50.0

var simulation: PourSimulation
var _pouring: bool = false
var _hold_time: float = 0.0
var _time_left: float = TIME_LIMIT
var _canvas: Control
var _time_label: Label
var _vibration_buttons: Array[Button] = []


func _start() -> void:
	var has_die: bool = bool(context.get(CONTEXT_HAS_DIE, false))
	simulation = PourSimulation.new(CAVITY_COUNT, DIE_INDEX if has_die else -1)
	var row: HBoxContainer = MinigameUi.row(self)
	_canvas = MinigameUi.canvas(row, CANVAS_SIZE, _draw_impression)
	var side: VBoxContainer = MinigameUi.side(row)
	_time_label = MinigameUi.text(side, "")
	MinigameUi.text(side, tr("MINIGAME_POUR_VIBRATION"))
	var vibration_row: HBoxContainer = HBoxContainer.new()
	side.add_child(vibration_row)
	var group: ButtonGroup = ButtonGroup.new()
	for level: int in PourSimulation.Vibration.size():
		var key: String = "MINIGAME_POUR_VIB_" + String(PourSimulation.Vibration.keys()[level])
		var button: Button = MinigameUi.button(vibration_row, tr(key), set_vibration.bind(level))
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = level == simulation.vibration
		_vibration_buttons.append(button)
	var pour_button: Button = MinigameUi.button(side, tr("MINIGAME_POUR_POUR"), Callable())
	pour_button.custom_minimum_size.y = 56.0
	pour_button.button_down.connect(func() -> void: _pouring = true)
	pour_button.button_up.connect(func() -> void: _pouring = false)
	_update_labels()


func _process(delta: float) -> void:
	if _done:
		return
	_time_left -= delta
	if _pouring or Input.is_action_pressed("interact"):
		_hold_time += delta
		simulation.pour((BASE_RATE + RATE_ACCELERATION * _hold_time) * delta, delta)
	else:
		_hold_time = 0.0
	if simulation.is_full() or _time_left <= 0.0:
		finish_pour()
	_update_labels()
	_canvas.queue_redraw()


func set_vibration(level: int) -> void:
	simulation.vibration = level as PourSimulation.Vibration


## Gießen beenden und bewerten (auch für Tests).
func finish_pour() -> void:
	if simulation.has_die_bubble():
		_fail("MSG_CAST_DIE_BUBBLE")
	else:
		_finish(simulation.get_score())


func _update_labels() -> void:
	_time_label.text = tr("MINIGAME_TIME_LEFT") % maxi(ceili(_time_left), 0)


func _draw_impression() -> void:
	var font: Font = get_theme_default_font()
	var step: float = CANVAS_SIZE.x / CAVITY_COUNT
	_canvas.draw_rect(Rect2(0, TOP, CANVAS_SIZE.x, CANVAS_SIZE.y - TOP), IMPRESSION_COLOR)
	for i: int in CAVITY_COUNT:
		var is_die: bool = i == simulation.die_index
		var width: float = DIE_WIDTH if is_die else CAVITY_WIDTH
		var depth: float = DIE_DEPTH if is_die else CAVITY_DEPTH
		var cavity: Rect2 = Rect2(step * (i + 0.5) - width * 0.5, TOP, width, depth)
		_canvas.draw_rect(cavity, Color.BLACK.lerp(IMPRESSION_COLOR, 0.3))
		var level: float = simulation.fill[i] / PourSimulation.CAVITY_VOLUME
		var filled: float = depth * level
		_canvas.draw_rect(Rect2(cavity.position.x, cavity.end.y - filled, width, filled), PLASTER_COLOR)
		var air_ratio: float = clampf(simulation.air[i] / PourSimulation.AIR_LIMIT, 0.0, 1.0)
		if air_ratio > 0.0:
			var color: Color = BUBBLE_COLOR if simulation.bubbles[i] else AIR_COLOR
			_canvas.draw_circle(cavity.get_center() + Vector2(0, depth * 0.2), 4.0 + 6.0 * air_ratio, color)
		if is_die:
			_canvas.draw_string(font, Vector2(cavity.position.x - 6, cavity.end.y + 16), tr("MINIGAME_POUR_DIE"),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	# Gipsstrahl über der Vertiefung, die gerade vollläuft
	var current: int = simulation.get_current_cavity()
	if current >= 0 and (_pouring or Input.is_action_pressed("interact")):
		var x: float = step * (current + 0.5)
		_canvas.draw_line(Vector2(x, 0), Vector2(x, TOP), PLASTER_COLOR, 6.0)

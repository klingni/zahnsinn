class_name PowderWeighMinigame
extends Minigame
## Pulver abwiegen: Gips schaufelweise auf die Waage geben und fein nachrieseln,
## bis das Zielgewicht stimmt. Eine Schaufel ist nie genau gleich voll.

const SCOOP_MIN_G: float = 9.0
const SCOOP_MAX_G: float = 14.0
const TRICKLE_G_PER_SECOND: float = 4.0
const REMOVE_G: float = 5.0
## Volle Punkte innerhalb ±1 g, keine mehr ab 10 g daneben.
const TOLERANCE_G: float = 1.0
const ZERO_AT_G: float = 10.0
const TIME_LIMIT: float = 15.0
const CANVAS_SIZE: Vector2 = Vector2(200, 230)
const POWDER_COLOR: Color = Color(0.93, 0.9, 0.82)
const SCALE_COLOR: Color = Color(0.75, 0.77, 0.8)
const DISPLAY_COLOR: Color = Color(0.15, 0.25, 0.2)
const DIGIT_COLOR: Color = Color(0.5, 1.0, 0.6)

var powder_g: float = 0.0
var target_g: float = DEFAULT_POWDER_G
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _trickling: bool = false
var _time_left: float = TIME_LIMIT
var _canvas: Control
var _amount_label: Label
var _time_label: Label


func _start() -> void:
	_rng.randomize()
	target_g = get_powder_g()
	var row: HBoxContainer = MinigameUi.row(self)
	_canvas = MinigameUi.canvas(row, CANVAS_SIZE, _draw_scale)
	var side: VBoxContainer = MinigameUi.side(row)
	MinigameUi.text(side, tr("MINIGAME_WEIGH_TARGET") % [roundi(target_g), tr(get_gypsum().display_name)])
	_amount_label = MinigameUi.big_text(side)
	_time_label = MinigameUi.text(side, "")
	MinigameUi.button(side, tr("MINIGAME_WEIGH_SCOOP"), scoop)
	var trickle_button: Button = MinigameUi.button(side, tr("MINIGAME_WEIGH_TRICKLE"), Callable())
	trickle_button.button_down.connect(func() -> void: _trickling = true)
	trickle_button.button_up.connect(func() -> void: _trickling = false)
	var row_small: HBoxContainer = HBoxContainer.new()
	side.add_child(row_small)
	MinigameUi.button(row_small, tr("MINIGAME_WEIGH_REMOVE"), remove_some)
	MinigameUi.button(row_small, tr("MINIGAME_DONE"), done)
	_update_labels()


func _process(delta: float) -> void:
	if _done:
		return
	_time_left -= delta
	if _trickling or Input.is_action_pressed("interact"):
		trickle(TRICKLE_G_PER_SECOND * delta)
	if _time_left <= 0.0:
		done()
	_update_labels()


## Eine Schaufel Pulver (ungefähr 9–14 g).
func scoop() -> void:
	add_powder(_rng.randf_range(SCOOP_MIN_G, SCOOP_MAX_G))


func trickle(grams: float) -> void:
	add_powder(grams)


func remove_some() -> void:
	add_powder(-REMOVE_G)


func add_powder(grams: float) -> void:
	powder_g = maxf(powder_g + grams, 0.0)
	_canvas.queue_redraw()


func done() -> void:
	_finish(MinigameRules.score_tolerance(powder_g, target_g, TOLERANCE_G, ZERO_AT_G))


func _update_labels() -> void:
	_amount_label.text = tr("MINIGAME_GRAMS") % TextFormat.decimal(powder_g)
	_time_label.text = tr("MINIGAME_TIME_LEFT") % maxi(ceili(_time_left), 0)


func _draw_scale() -> void:
	var w: float = CANVAS_SIZE.x
	var h: float = CANVAS_SIZE.y
	# Waage mit Anzeige
	_canvas.draw_rect(Rect2(20, h - 50, w - 40, 40), SCALE_COLOR)
	_canvas.draw_rect(Rect2(w * 0.5 - 45, h - 42, 90, 24), DISPLAY_COLOR)
	_canvas.draw_string(get_theme_default_font(), Vector2(w * 0.5 - 38, h - 24),
		TextFormat.decimal(powder_g), HORIZONTAL_ALIGNMENT_LEFT, 76, 18, DIGIT_COLOR)
	_canvas.draw_rect(Rect2(30, h - 62, w - 60, 12), SCALE_COLOR.darkened(0.2))
	# Anmischbecher mit Pulverhaufen
	var bowl: Rect2 = Rect2(w * 0.5 - 50, h - 130, 100, 68)
	var fill_ratio: float = clampf(powder_g / (target_g * 1.5), 0.0, 1.0)
	var heap: float = bowl.size.y * fill_ratio
	_canvas.draw_rect(Rect2(bowl.position.x + 4, bowl.end.y - heap, bowl.size.x - 8, heap), POWDER_COLOR)
	_canvas.draw_polyline(PackedVector2Array([
		bowl.position, Vector2(bowl.position.x + 6, bowl.end.y), Vector2(bowl.end.x - 6, bowl.end.y),
		Vector2(bowl.end.x, bowl.position.y),
	]), Color.WHITE, 3.0)

class_name PlasterMixMinigame
extends Minigame
## Wasser abmessen: Wasser für die abgewogene Gipsmenge nach Herstellerangabe
## dosieren. Je länger man die Taste hält, desto schneller läuft es – kurze
## Stöße sind genauer.

## Toleranz und Nullpunkt relativ zur Wassermenge (bei 21 ml: ±0,8 ml, 0 ab 4,6 ml).
const TOLERANCE_RATIO: float = 0.04
const ZERO_RATIO: float = 0.22
## Messzylinder fasst so viel mehr als nötig.
const BEAKER_RATIO: float = 1.7
## Durchfluss in ml/s bei 21 ml Zielmenge: Startwert plus Beschleunigung beim Halten.
## Bei größeren Mengen läuft es entsprechend schneller.
const REFERENCE_ML: float = 21.0
const BASE_FLOW: float = 2.0
const FLOW_ACCELERATION: float = 5.0
## Zeitlimit in echten Sekunden.
const TIME_LIMIT: float = 15.0
const BEAKER_SIZE: Vector2 = Vector2(110, 230)
const WATER_COLOR: Color = Color(0.45, 0.7, 0.95)
const TARGET_COLOR: Color = Color(0.3, 0.85, 0.4, 0.45)
const GLASS_COLOR: Color = Color(0.9, 0.93, 0.97)
const GLASS_WIDTH: float = 3.0

var water_ml: float = 0.0
var target_ml: float = REFERENCE_ML
var max_ml: float = REFERENCE_ML * BEAKER_RATIO
var _pouring: bool = false
var _hold_time: float = 0.0
var _time_left: float = TIME_LIMIT
var _beaker: Control
var _amount_label: Label
var _time_label: Label


func _start() -> void:
	var gypsum: GypsumData = get_gypsum()
	target_ml = gypsum.water_ml_per_100g * get_powder_g() / 100.0
	max_ml = target_ml * BEAKER_RATIO
	var row: HBoxContainer = MinigameUi.row(self)
	_beaker = MinigameUi.canvas(row, BEAKER_SIZE + Vector2(20, 20), _draw_beaker)
	var side: VBoxContainer = MinigameUi.side(row)
	MinigameUi.text(side, tr("MINIGAME_PLASTER_RECIPE") % [
		roundi(get_powder_g()), tr(gypsum.display_name),
		TextFormat.decimal(gypsum.water_ml_per_100g), TextFormat.decimal(target_ml),
	])
	_amount_label = MinigameUi.big_text(side)
	_time_label = MinigameUi.text(side, "")
	var pour_button: Button = MinigameUi.button(side, tr("MINIGAME_PLASTER_POUR"), Callable())
	pour_button.button_down.connect(func() -> void: _pouring = true)
	pour_button.button_up.connect(_stop_pouring)
	MinigameUi.button(side, tr("MINIGAME_DONE"), mix)
	_update_labels()


func _process(delta: float) -> void:
	if _done:
		return
	_time_left -= delta
	if _pouring or Input.is_action_pressed("interact"):
		_hold_time += delta
		var flow_scale: float = target_ml / REFERENCE_ML
		pour(delta * (BASE_FLOW + FLOW_ACCELERATION * _hold_time) * flow_scale)
	else:
		_hold_time = 0.0
	if _time_left <= 0.0 or water_ml >= max_ml:
		mix()
	_update_labels()


func _stop_pouring() -> void:
	_pouring = false
	_hold_time = 0.0


## Wasser zugeben (auch von Tests aufrufbar).
func pour(ml: float) -> void:
	water_ml = minf(water_ml + ml, max_ml)
	_beaker.queue_redraw()


## Fertig: bewerten.
func mix() -> void:
	_finish(MinigameRules.score_tolerance(water_ml, target_ml, target_ml * TOLERANCE_RATIO, target_ml * ZERO_RATIO))


func _update_labels() -> void:
	_amount_label.text = tr("MINIGAME_PLASTER_AMOUNT") % TextFormat.decimal(water_ml)
	_time_label.text = tr("MINIGAME_TIME_LEFT") % maxi(ceili(_time_left), 0)


func _draw_beaker() -> void:
	var origin: Vector2 = Vector2(10, 10)
	var per_ml: float = BEAKER_SIZE.y / max_ml
	var bottom: float = origin.y + BEAKER_SIZE.y
	# Zielbereich (Toleranz) als grünes Band
	var tolerance: float = target_ml * TOLERANCE_RATIO
	var band_top: float = bottom - (target_ml + tolerance) * per_ml
	_beaker.draw_rect(Rect2(origin.x, band_top, BEAKER_SIZE.x, 2.0 * tolerance * per_ml), TARGET_COLOR)
	var water_height: float = water_ml * per_ml
	_beaker.draw_rect(Rect2(origin.x, bottom - water_height, BEAKER_SIZE.x, water_height), WATER_COLOR)
	_beaker.draw_polyline(PackedVector2Array([
		origin, Vector2(origin.x, bottom), Vector2(origin.x + BEAKER_SIZE.x, bottom),
		Vector2(origin.x + BEAKER_SIZE.x, origin.y),
	]), GLASS_COLOR, GLASS_WIDTH)

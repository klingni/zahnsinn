class_name PlasterMixMinigame
extends Minigame
## Gips anmischen: Wasser für 100 g Superhartgips dosieren. Je länger man die
## Taste hält, desto schneller läuft es – kurze Stöße sind genauer.

## Herstellerangabe: Milliliter Wasser auf 100 g Pulver.
const TARGET_ML: float = 23.0
## Innerhalb dieser Abweichung gibt es volle Punkte, ab `ZERO_AT_ML` keine mehr.
const TOLERANCE_ML: float = 0.8
const ZERO_AT_ML: float = 5.0
const MAX_ML: float = 40.0
## Durchfluss in ml/s: Startwert plus Beschleunigung, solange gehalten wird.
const BASE_FLOW: float = 2.0
const FLOW_ACCELERATION: float = 5.0
## Zeitlimit in echten Sekunden.
const TIME_LIMIT: float = 25.0
const BEAKER_SIZE: Vector2 = Vector2(110, 230)
const WATER_COLOR: Color = Color(0.45, 0.7, 0.95)
const TARGET_COLOR: Color = Color(0.3, 0.85, 0.4, 0.45)
const GLASS_COLOR: Color = Color(0.9, 0.93, 0.97)
const GLASS_WIDTH: float = 3.0

var water_ml: float = 0.0
var _pouring: bool = false
var _hold_time: float = 0.0
var _time_left: float = TIME_LIMIT
var _beaker: Control
var _amount_label: Label
var _time_label: Label
var _pour_button: Button


func _start() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 24)
	add_child(row)
	_beaker = Control.new()
	_beaker.custom_minimum_size = BEAKER_SIZE + Vector2(20, 20)
	_beaker.draw.connect(_draw_beaker)
	row.add_child(_beaker)
	var side: VBoxContainer = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 12)
	row.add_child(side)
	var recipe: Label = Label.new()
	recipe.text = tr("MINIGAME_PLASTER_RECIPE") % TARGET_ML
	recipe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(recipe)
	_amount_label = Label.new()
	_amount_label.add_theme_font_size_override("font_size", 28)
	side.add_child(_amount_label)
	_time_label = Label.new()
	side.add_child(_time_label)
	_pour_button = Button.new()
	_pour_button.text = tr("MINIGAME_PLASTER_POUR")
	_pour_button.custom_minimum_size.y = 48
	_pour_button.button_down.connect(func() -> void: _pouring = true)
	_pour_button.button_up.connect(_stop_pouring)
	side.add_child(_pour_button)
	var mix_button: Button = Button.new()
	mix_button.text = tr("MINIGAME_PLASTER_MIX")
	mix_button.custom_minimum_size.y = 40
	mix_button.pressed.connect(mix)
	side.add_child(mix_button)
	_update_labels()


func _process(delta: float) -> void:
	if _done:
		return
	_time_left -= delta
	if _pouring or Input.is_action_pressed("interact"):
		_hold_time += delta
		pour(delta * (BASE_FLOW + FLOW_ACCELERATION * _hold_time))
	else:
		_hold_time = 0.0
	if _time_left <= 0.0 or water_ml >= MAX_ML:
		mix()
	_update_labels()


func _stop_pouring() -> void:
	_pouring = false
	_hold_time = 0.0


## Wasser zugeben (auch von Tests aufrufbar).
func pour(ml: float) -> void:
	water_ml = minf(water_ml + ml, MAX_ML)
	_beaker.queue_redraw()


## Fertig: anmischen und bewerten.
func mix() -> void:
	_finish(MinigameRules.score_plaster(water_ml, TARGET_ML, TOLERANCE_ML, ZERO_AT_ML))


func _update_labels() -> void:
	# Deutsche Schreibweise mit Dezimalkomma
	_amount_label.text = tr("MINIGAME_PLASTER_AMOUNT") % ("%.1f" % water_ml).replace(".", ",")
	_time_label.text = tr("MINIGAME_TIME_LEFT") % maxi(ceili(_time_left), 0)


func _draw_beaker() -> void:
	var origin: Vector2 = Vector2(10, 10)
	var per_ml: float = BEAKER_SIZE.y / MAX_ML
	var bottom: float = origin.y + BEAKER_SIZE.y
	# Zielbereich (Toleranz) als grünes Band
	var band_top: float = bottom - (TARGET_ML + TOLERANCE_ML) * per_ml
	_beaker.draw_rect(Rect2(origin.x, band_top, BEAKER_SIZE.x, 2.0 * TOLERANCE_ML * per_ml), TARGET_COLOR)
	var water_height: float = water_ml * per_ml
	_beaker.draw_rect(Rect2(origin.x, bottom - water_height, BEAKER_SIZE.x, water_height), WATER_COLOR)
	_beaker.draw_polyline(PackedVector2Array([
		origin, Vector2(origin.x, bottom), Vector2(origin.x + BEAKER_SIZE.x, bottom),
		Vector2(origin.x + BEAKER_SIZE.x, origin.y),
	]), GLASS_COLOR, GLASS_WIDTH)

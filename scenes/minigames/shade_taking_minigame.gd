class_name ShadeTakingMinigame
extends Minigame
## Farbnahme: Der Patient sitzt im Labor. Seinen Zahn mit den Mustern der
## Farbskala vergleichen und das passende anklicken.

## Ungefähre Darstellung der klassischen Farbskala am Bildschirm.
const SHADE_COLORS: Dictionary[String, Color] = {
	"A1": Color(0.96, 0.93, 0.85),
	"A2": Color(0.94, 0.89, 0.76),
	"A3": Color(0.92, 0.85, 0.69),
	"A3,5": Color(0.89, 0.8, 0.62),
	"A4": Color(0.84, 0.74, 0.55),
	"B1": Color(0.97, 0.95, 0.87),
	"B2": Color(0.94, 0.9, 0.75),
	"B3": Color(0.91, 0.84, 0.64),
}
## Licht im Behandlungsraum schwankt etwas – so leicht soll es nicht sein.
const LIGHT_VARIATION: float = 0.02
const TOOTH_SIZE: Vector2 = Vector2(86, 104)
const TAB_SIZE: Vector2 = Vector2(48, 70)
const CORNER_RADIUS: int = 18
const TIME_LIMIT: float = 20.0
## Neutrales Grau, damit die Umgebung den Farbeindruck nicht verfälscht.
const BACKDROP_COLOR: Color = Color(0.7, 0.7, 0.7)
const BACKDROP_RADIUS: int = 16
const BACKDROP_PADDING: float = 10.0
const HOVER_COLOR: Color = Color(0.31, 0.72, 0.62)
const GUM_COLOR: Color = Color(0.85, 0.45, 0.5)

var _time_left: float = TIME_LIMIT
var _time_label: Label
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _start() -> void:
	_rng.randomize()
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	var backdrop: PanelContainer = PanelContainer.new()
	backdrop.add_theme_stylebox_override("panel", _make_backdrop_style())
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	backdrop.add_child(column)
	var patient_row: HBoxContainer = HBoxContainer.new()
	patient_row.alignment = BoxContainer.ALIGNMENT_CENTER
	patient_row.add_theme_constant_override("separation", 16)
	column.add_child(patient_row)
	var tooth: Panel = Panel.new()
	tooth.custom_minimum_size = TOOTH_SIZE
	var actual: String = str(context.get(CONTEXT_ACTUAL_SHADE, ""))
	var light: float = _rng.randf_range(-LIGHT_VARIATION, LIGHT_VARIATION)
	tooth.add_theme_stylebox_override("panel", _make_tooth_style(get_shade_color(actual).lightened(light), GUM_COLOR))
	patient_row.add_child(tooth)
	var caption: Label = Label.new()
	caption.text = tr("MINIGAME_SHADE_PATIENT")
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.custom_minimum_size.x = 330
	patient_row.add_child(caption)
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	column.add_child(tabs)
	for shade: String in get_shade_scale():
		var tab: Button = Button.new()
		tab.custom_minimum_size = TAB_SIZE
		tab.text = TextFormat.shade(shade)
		tab.vertical_icon_alignment = VERTICAL_ALIGNMENT_BOTTOM
		var style: StyleBoxFlat = _make_tooth_style(get_shade_color(shade), Color.TRANSPARENT)
		tab.add_theme_stylebox_override("normal", style)
		tab.add_theme_stylebox_override("hover", _make_tooth_style(get_shade_color(shade), HOVER_COLOR))
		tab.add_theme_stylebox_override("pressed", style)
		tab.add_theme_color_override("font_color", Color.BLACK)
		tab.add_theme_color_override("font_hover_color", Color.BLACK)
		tab.pressed.connect(choose.bind(shade))
		tabs.add_child(tab)
	_time_label = Label.new()
	column.add_child(_time_label)


func get_shade_scale() -> PackedStringArray:
	return context.get(CONTEXT_SHADE_SCALE, PackedStringArray()) as PackedStringArray


func get_shade_color(shade: String) -> Color:
	return SHADE_COLORS.get(shade, Color.WHITE)


## Farbe wählen (auch von Tests aufrufbar). Die Wahl landet im Kontext.
func choose(shade: String) -> void:
	context[CONTEXT_CHOSEN_SHADE] = shade
	var actual: String = str(context.get(CONTEXT_ACTUAL_SHADE, ""))
	_finish(MinigameRules.score_shade(shade, actual, get_shade_scale()))


func _process(delta: float) -> void:
	if _done:
		return
	_time_left -= delta
	_time_label.text = tr("MINIGAME_TIME_LEFT") % maxi(ceili(_time_left), 0)
	if _time_left <= 0.0:
		# Zu lange gestarrt: Das Auge ermüdet, der Patient will nach Hause.
		_finish(0.0)


func _make_backdrop_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKDROP_COLOR
	style.set_corner_radius_all(BACKDROP_RADIUS)
	style.set_content_margin_all(BACKDROP_PADDING)
	return style


func _make_tooth_style(color: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_bottom_left = CORNER_RADIUS
	style.corner_radius_bottom_right = CORNER_RADIUS
	style.corner_radius_top_left = CORNER_RADIUS / 3
	style.corner_radius_top_right = CORNER_RADIUS / 3
	style.border_color = border
	style.border_width_top = 6 if border.a > 0.0 else 0
	return style

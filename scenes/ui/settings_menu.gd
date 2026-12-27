class_name SettingsMenu
extends Control
## Einstellungen: Lautstärke, Maus-Empfindlichkeit, Grafik und Sprache.
## Änderungen wirken sofort und werden beim Schließen gespeichert.
## Die Sprache lässt sich nur im Hauptmenü ändern (dort wird neu geladen).

signal closed
## Die Sprache wurde geändert – der Aufrufer sollte seine Texte neu aufbauen.
signal language_changed

const SLIDER_WIDTH: float = 220.0
const PERCENT: float = 100.0
const VOLUME_STEP: float = 0.05
const SENSITIVITY_STEP: float = 0.05
const RENDER_SCALE_STEP: float = 0.05

var _rows: GridContainer
var _language_label: Label
var _language: OptionButton
var _close_button: Button


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.07, 0.2, 0.23, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)
	var title: Label = Label.new()
	title.text = "SETTINGS_TITLE"
	title.theme_type_variation = &"DialogTitle"
	content.add_child(title)
	_rows = GridContainer.new()
	_rows.columns = 2
	_rows.add_theme_constant_override("h_separation", 16)
	_rows.add_theme_constant_override("v_separation", 10)
	content.add_child(_rows)
	_add_slider("SETTINGS_MASTER_VOLUME", 0.0, 1.0, VOLUME_STEP, Settings.master_volume,
		func(v: float) -> void: Settings.master_volume = v)
	_add_slider("SETTINGS_EFFECTS_VOLUME", 0.0, 1.0, VOLUME_STEP, Settings.effects_volume,
		func(v: float) -> void: Settings.effects_volume = v)
	_add_slider("SETTINGS_MOUSE", Settings.MOUSE_SENSITIVITY_MIN, Settings.MOUSE_SENSITIVITY_MAX,
		SENSITIVITY_STEP, Settings.mouse_sensitivity, func(v: float) -> void: Settings.mouse_sensitivity = v)
	_add_slider("SETTINGS_RENDER_SCALE", Settings.RENDER_SCALE_MIN, Settings.RENDER_SCALE_MAX,
		RENDER_SCALE_STEP, Settings.render_scale, func(v: float) -> void: Settings.render_scale = v)
	_add_toggle("SETTINGS_SHADOWS", Settings.shadows, func(on: bool) -> void: Settings.shadows = on)
	# Vollbild steuert im Browser der Browser selbst (F11).
	if not OS.has_feature("web"):
		_add_toggle("SETTINGS_FULLSCREEN", Settings.fullscreen, func(on: bool) -> void: Settings.fullscreen = on)
	_add_choice("SETTINGS_TOUCH", Settings.TOUCH_MODES, "SETTINGS_TOUCH_", Settings.touch_controls,
		func(mode: String) -> void: Settings.touch_controls = mode)
	_language_label = Label.new()
	_language_label.text = "SETTINGS_LANGUAGE"
	_rows.add_child(_language_label)
	_language = OptionButton.new()
	for code: String in Settings.LANGUAGES:
		_language.add_item("SETTINGS_LANGUAGE_" + code.to_upper())
	_language.item_selected.connect(_on_language_selected)
	_rows.add_child(_language)
	_close_button = Button.new()
	_close_button.theme_type_variation = &"MainButton"
	_close_button.text = "SETTINGS_CLOSE"
	_close_button.pressed.connect(close)
	content.add_child(_close_button)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


## `allow_language`: Sprache wählbar (nur im Hauptmenü).
func open(allow_language: bool) -> void:
	_language_label.visible = allow_language
	_language.visible = allow_language
	_language.select(maxi(Settings.LANGUAGES.find(Settings.language), 0))
	visible = true
	_close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	Settings.save_settings()
	closed.emit()


func _on_language_selected(index: int) -> void:
	Settings.language = Settings.LANGUAGES[index]
	Settings.apply()
	Settings.save_settings()
	language_changed.emit()


func _add_slider(label_key: String, min_value: float, max_value: float, step: float, value: float, setter: Callable) -> void:
	var label: Label = Label.new()
	label.text = label_key
	_rows.add_child(label)
	var row: HBoxContainer = HBoxContainer.new()
	var slider: HSlider = HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = value
	slider.custom_minimum_size.x = SLIDER_WIDTH
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var value_label: Label = Label.new()
	value_label.custom_minimum_size.x = 56
	value_label.text = "%d %%" % roundi(value * PERCENT)
	slider.value_changed.connect(func(v: float) -> void:
		setter.call(v)
		value_label.text = "%d %%" % roundi(v * PERCENT)
		Settings.apply()
	)
	row.add_child(slider)
	row.add_child(value_label)
	_rows.add_child(row)


## Auswahlliste; `key_prefix` + Wert in Großbuchstaben ergibt den Anzeigetext.
func _add_choice(label_key: String, values: PackedStringArray, key_prefix: String, value: String, setter: Callable) -> void:
	var label: Label = Label.new()
	label.text = label_key
	_rows.add_child(label)
	var choice: OptionButton = OptionButton.new()
	for entry: String in values:
		choice.add_item(key_prefix + entry.to_upper())
	choice.select(maxi(values.find(value), 0))
	choice.item_selected.connect(func(index: int) -> void:
		setter.call(values[index])
		Settings.apply()
	)
	_rows.add_child(choice)


func _add_toggle(label_key: String, value: bool, setter: Callable) -> void:
	var label: Label = Label.new()
	label.text = label_key
	_rows.add_child(label)
	var toggle: CheckButton = CheckButton.new()
	toggle.button_pressed = value
	toggle.toggled.connect(func(on: bool) -> void:
		setter.call(on)
		Settings.apply()
	)
	_rows.add_child(toggle)

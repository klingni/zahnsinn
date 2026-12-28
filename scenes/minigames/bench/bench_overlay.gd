class_name BenchOverlay
extends Control
## Hinweise der Arbeitsansicht: unten Aufgabe und Handgriff als Plaketten,
## links die Tasten zum Abschließen und Weggehen. Kein Fenster, keine Knöpfe –
## auf dem Handy übernehmen die Touch-Knöpfe.

const MARGIN: float = 12.0
const SEPARATION: int = 6
## Auf dem Handy bleibt rechts Platz für die Knöpfe.
const TASK_WIDTH: float = 800.0

var _title: Label
var _goal: Label
var _action_row: HBoxContainer
var _action_cap: PanelContainer
var _action: Label
var _hint: Label
var _confirm: Label
var _confirm_pill: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var is_touch: bool = Settings.is_touch_enabled()
	var stack: VBoxContainer = VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.alignment = BoxContainer.ALIGNMENT_END
	stack.add_theme_constant_override("separation", SEPARATION)
	add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	stack.grow_horizontal = Control.GROW_DIRECTION_BOTH
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stack.offset_bottom = -MARGIN
	var task: VBoxContainer = _add_pill(stack)
	_title = _add_label(task, &"HudTitle")
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size.x = TASK_WIDTH
	_goal = _add_label(task, &"HudHint")
	var action: VBoxContainer = _add_pill(stack)
	_action_row = HBoxContainer.new()
	_action_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_action_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action.add_child(_action_row)
	_action_cap = KeyHint.make_cap("")
	_action_row.add_child(_action_cap)
	_action = _add_label(_action_row, &"HudValue")
	_hint = _add_label(action, &"HudHint")
	if not is_touch:
		_add_keys()


func set_task(title: String, goal: String) -> void:
	_title.text = title
	_title.visible = not title.is_empty()
	_goal.text = goal


## `action`: „[E] halten: Wasser eingießen“; `hint`: kleiner Zusatz darunter.
func set_action(action: String, hint: String = "") -> void:
	var parts: PackedStringArray = KeyHint.split(action)
	(_action_cap.get_child(0) as Label).text = parts[0]
	_action_cap.visible = not parts[0].is_empty() and not Settings.is_touch_enabled()
	_action.text = parts[1] if _action_cap.visible else parts[1].left(1).to_upper() + parts[1].substr(1)
	_hint.text = hint
	_hint.visible = not hint.is_empty()


## Beschriftung der Abschluss-Taste („[F] Deckel drauf“), leer = ausblenden.
func set_confirm(text: String) -> void:
	if _confirm != null:
		_confirm_pill.visible = not text.is_empty()
		_confirm.text = KeyHint.split(text)[1]


func get_action_text() -> String:
	return _action.text


func _add_pill(parent: Control) -> VBoxContainer:
	var pill: PanelContainer = PanelContainer.new()
	pill.theme_type_variation = &"HudPill"
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(pill)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 2)
	pill.add_child(lines)
	return lines


func _add_label(parent: Control, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _add_keys() -> void:
	var keys: VBoxContainer = VBoxContainer.new()
	keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(keys)
	keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys.offset_left = MARGIN
	keys.offset_bottom = -MARGIN
	for text: String in [tr("BENCH_CONFIRM"), tr("BENCH_LEAVE")]:
		var parts: PackedStringArray = KeyHint.split(text)
		var pill: PanelContainer = PanelContainer.new()
		pill.theme_type_variation = &"HudPill"
		pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		keys.add_child(pill)
		var row: HBoxContainer = HBoxContainer.new()
		pill.add_child(row)
		row.add_child(KeyHint.make_cap(parts[0]))
		var label: Label = _add_label(row, &"HudHint")
		label.text = parts[1]
		if _confirm == null:
			_confirm = label
			_confirm_pill = pill

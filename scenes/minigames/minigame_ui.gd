class_name MinigameUi
extends RefCounted
## Kleine Bausteine für die Oberflächen der Minispiele (Zeile mit Zeichenfläche
## links und Bedienung rechts), damit jedes Minispiel gleich aussieht.

const SIDE_SEPARATION: int = 10
const ROW_SEPARATION: int = 20
const BIG_FONT_SIZE: int = 26
const BUTTON_HEIGHT: float = 46.0
const MAT_PADDING: int = 8


static func row(parent: Control) -> HBoxContainer:
	var box: HBoxContainer = HBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", ROW_SEPARATION)
	parent.add_child(box)
	return box


## Zeichenfläche fester Größe; `painter` zeichnet (mit `draw_*` auf der Fläche).
static func canvas(parent: Control, canvas_size: Vector2, painter: Callable) -> Control:
	var area: Control = Control.new()
	area.custom_minimum_size = canvas_size
	area.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	area.draw.connect(painter)
	# Dunkle Arbeitsmatte unter der Zeichnung, damit helle Teile gut zu sehen sind
	var frame: MarginContainer = MarginContainer.new()
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mat: Panel = Panel.new()
	mat.theme_type_variation = &"MinigameMat"
	frame.add_child(mat)
	var padding: MarginContainer = MarginContainer.new()
	for edge: String in ["left", "right", "top", "bottom"]:
		padding.add_theme_constant_override("margin_" + edge, MAT_PADDING)
	padding.add_child(area)
	frame.add_child(padding)
	parent.add_child(frame)
	return area


static func side(parent: Control) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", SIDE_SEPARATION)
	parent.add_child(box)
	return box


static func text(parent: Control, value: String) -> Label:
	var label: Label = Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


static func big_text(parent: Control) -> Label:
	var label: Label = text(parent, "")
	label.theme_type_variation = &"SlipValue"
	label.add_theme_font_size_override("font_size", BIG_FONT_SIZE)
	return label


## Knopf; `on_pressed` darf leer sein (z. B. für Halte-Knöpfe mit button_down/up).
static func button(parent: Control, caption: String, on_pressed: Callable) -> Button:
	var node: Button = Button.new()
	node.text = caption
	node.custom_minimum_size.y = BUTTON_HEIGHT
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if on_pressed.is_valid():
		node.pressed.connect(on_pressed)
	parent.add_child(node)
	return node


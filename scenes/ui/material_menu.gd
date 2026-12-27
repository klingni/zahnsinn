class_name MaterialMenu
extends Control
## Auswahl eines Rohlings an der Fräsmaschine (CAM).

const BUTTON_MIN_HEIGHT: float = 46.0
const SWATCH_SIZE: int = 44
const SWATCH_EDGE: float = 3.0
const SWATCH_EDGE_COLOR: Color = Color(0.13, 0.27, 0.31)

var _on_selected: Callable = Callable()

@onready var _hint: Label = %Hint
@onready var _buttons: VBoxContainer = %MaterialButtons
@onready var _cancel: Button = %CancelButton


func _ready() -> void:
	visible = false
	EventBus.material_selection_requested.connect(_open)
	_cancel.pressed.connect(_choose.bind(null))


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		_choose(null)
		get_viewport().set_input_as_handled()


func _open(materials: Array[MaterialData], order_shade: String, on_selected: Callable) -> void:
	_on_selected = on_selected
	_hint.text = "" if order_shade.is_empty() else tr("MILLING_MENU_HINT") % TextFormat.shade(order_shade)
	for child: Node in _buttons.get_children():
		child.queue_free()
	for material: MaterialData in materials:
		var button: Button = Button.new()
		button.text = tr("MATERIAL_LINE") % [tr(material.display_name), material.cost_per_unit]
		button.custom_minimum_size.y = BUTTON_MIN_HEIGHT
		button.icon = _make_swatch(material.preview_color)
		for color_name: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			button.add_theme_color_override(color_name, Color.WHITE)
		button.pressed.connect(_choose.bind(material))
		_buttons.add_child(button)
	visible = true
	EventBus.modal_ui_changed.emit(true)
	if _buttons.get_child_count() > 0:
		(_buttons.get_child(0) as Button).grab_focus()


func _choose(material: MaterialData) -> void:
	if not visible:
		return
	visible = false
	EventBus.modal_ui_changed.emit(false)
	var callback: Callable = _on_selected
	_on_selected = Callable()
	if callback.is_valid():
		callback.call(material)


## Runder Farbtupfer als Knopfsymbol.
static func _make_swatch(color: Color) -> Texture2D:
	var image: Image = Image.create_empty(SWATCH_SIZE, SWATCH_SIZE, false, Image.FORMAT_RGBA8)
	var center: Vector2 = Vector2.ONE * (SWATCH_SIZE - 1) * 0.5
	var radius: float = SWATCH_SIZE * 0.5 - 1.0
	for y: int in SWATCH_SIZE:
		for x: int in SWATCH_SIZE:
			var distance: float = Vector2(x, y).distance_to(center)
			var tone: Color = color if distance < radius - SWATCH_EDGE else SWATCH_EDGE_COLOR
			image.set_pixel(x, y, Color(tone, clampf(radius - distance + 0.5, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)

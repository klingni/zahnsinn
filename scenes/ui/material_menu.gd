class_name MaterialMenu
extends Control
## Auswahl eines Rohlings an der Fräsmaschine (CAM).

const BUTTON_MIN_HEIGHT: float = 40.0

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

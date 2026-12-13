class_name MinigameHost
extends Control
## Zeigt ein Minispiel modal an und meldet das Ergebnis an die Station zurück.
## Abbrechen (Esc oder Knopf) liefert `CANCELLED` – dann wird nichts eingelegt.

const CANCELLED: float = -1.0

var _callback: Callable = Callable()
var _game: Minigame

@onready var _title: Label = %Title
@onready var _instructions: Label = %Instructions
@onready var _slot: MarginContainer = %GameSlot
@onready var _cancel: Button = %CancelButton


func _ready() -> void:
	visible = false
	EventBus.minigame_requested.connect(_open)
	_cancel.pressed.connect(_close.bind(CANCELLED))


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		_close(CANCELLED)
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return visible


## Das laufende Minispiel (für Tests).
func get_game() -> Minigame:
	return _game


func _open(data: MinigameData, context: Dictionary, on_finished: Callable) -> void:
	if visible:
		on_finished.call(CANCELLED)
		return
	_callback = on_finished
	_title.text = tr(data.title)
	_instructions.text = tr(data.instructions)
	_game = data.scene.instantiate() as Minigame
	_slot.add_child(_game)
	_game.finished.connect(_close)
	visible = true
	EventBus.modal_ui_changed.emit(true)
	_game.begin(context)


func _close(score: float) -> void:
	if not visible:
		return
	visible = false
	EventBus.modal_ui_changed.emit(false)
	if _game != null:
		_game.queue_free()
		_game = null
	var callback: Callable = _callback
	_callback = Callable()
	if callback.is_valid():
		callback.call(score)

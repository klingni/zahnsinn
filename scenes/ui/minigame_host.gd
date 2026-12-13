class_name MinigameHost
extends Control
## Zeigt ein Minispiel modal an und meldet das Ergebnis an die Station zurück.
## Abbrechen (Esc oder Knopf) liefert `CANCELLED` – dann wird nichts eingelegt.
##
## Ketten (`MinigameData.stages`) laufen Abschnitt für Abschnitt im selben
## Fenster; gemeldet wird der Durchschnitt. Ist ein Abschnitt misslungen
## (`Minigame.CONTEXT_FAILED`), endet die Kette sofort.

const CANCELLED: float = -1.0

var _callback: Callable = Callable()
var _game: Minigame
var _data: MinigameData
var _context: Dictionary = {}
var _stage_index: int = 0
var _stage_scores: Array[float] = []

@onready var _title: Label = %Title
@onready var _stage: Label = %Stage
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


## Abschnitt der Kette, der gerade läuft (0 bei einzelnen Minispielen).
func get_stage_index() -> int:
	return _stage_index


func _open(data: MinigameData, context: Dictionary, on_finished: Callable) -> void:
	if visible:
		on_finished.call(CANCELLED)
		return
	_callback = on_finished
	_data = data
	_context = context
	_stage_index = 0
	_stage_scores.clear()
	_title.text = tr(data.title)
	visible = true
	EventBus.modal_ui_changed.emit(true)
	_start_stage()


func _start_stage() -> void:
	var game_data: MinigameData = _data
	_stage.visible = _data.is_chain()
	if _data.is_chain():
		var stage: MinigameStageData = _data.stages[_stage_index]
		game_data = stage.minigame
		_context.merge(stage.parameters, true)
		_stage.text = _get_stage_text(game_data)
	_instructions.text = tr(game_data.instructions)
	_game = game_data.scene.instantiate() as Minigame
	_slot.add_child(_game)
	_game.finished.connect(_on_game_finished)
	_game.begin(_context)


## „Schritt 2 von 6 · Gegenkiefer: Wasser abmessen – bisher 100 %, 80 %“
func _get_stage_text(game_data: MinigameData) -> String:
	var name_text: String = tr(game_data.title)
	var label: String = str(_context.get(Minigame.CONTEXT_LABEL, ""))
	if not label.is_empty():
		name_text = tr("MINIGAME_STAGE_LABEL") % [tr(label), name_text]
	var text: String = tr("MINIGAME_STAGE") % [_stage_index + 1, _data.stages.size(), name_text]
	if not _stage_scores.is_empty():
		var parts: PackedStringArray = PackedStringArray()
		for score: float in _stage_scores:
			parts.append(tr("MINIGAME_PERCENT") % roundi(score * 100.0))
		text += tr("MINIGAME_STAGE_SO_FAR") % ", ".join(parts)
	return text


func _on_game_finished(score: float) -> void:
	_remove_game()
	if not _data.is_chain():
		_close(score)
		return
	_stage_scores.append(score)
	_stage_index += 1
	if _stage_index < _data.stages.size() and not bool(_context.get(Minigame.CONTEXT_FAILED, false)):
		_start_stage()
		return
	_close(MinigameData.combine_scores(_stage_scores))


func _remove_game() -> void:
	if _game == null:
		return
	_slot.remove_child(_game)
	_game.queue_free()
	_game = null


func _close(score: float) -> void:
	if not visible:
		return
	visible = false
	EventBus.modal_ui_changed.emit(false)
	_remove_game()
	var callback: Callable = _callback
	_callback = Callable()
	if callback.is_valid():
		callback.call(score)

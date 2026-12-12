class_name DroppedWorkpiece
extends StaticBody3D
## Ein abgelegtes Werkstück, das der Spieler wieder aufnehmen kann.

const GROUP: StringName = &"dropped_workpieces"

var workpiece: Workpiece

@onready var _visual: WorkpieceVisual = $WorkpieceVisual
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	add_to_group(GROUP)
	_interactable.display_name = tr("ITEM_TITLE") % [workpiece.order_id, tr(Workpiece.get_state_key(workpiece.state))]
	_interactable.prompt_provider = _get_prompt
	_interactable.interaction_handler = _interact
	_visual.show_workpiece(workpiece)


func _get_prompt(player: Player) -> String:
	if player.is_holding():
		return tr("STATUS_HANDS_FULL")
	return tr("PROMPT_PICK_UP") % workpiece.order_id


func _interact(player: Player) -> void:
	if player.is_holding():
		return
	player.hold(workpiece)
	queue_free()

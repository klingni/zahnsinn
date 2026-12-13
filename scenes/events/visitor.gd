class_name Visitor
extends StaticBody3D
## Ein Zahnarzt, der persönlich im Labor vorbeischaut. Spricht der Spieler
## ihn an, meldet er `talked_to`; den Rest entscheidet das Ereignis-System.

signal talked_to

var practice: PracticeData

@onready var _label: Label3D = $NameLabel
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	var dentist: String = tr(practice.dentist_name) if practice != null else ""
	_label.text = dentist
	_interactable.display_name = practice.display_name if practice != null else ""
	_interactable.prompt_provider = func(_player: Player) -> String:
		return tr("PROMPT_ACTION") % (tr("VISITOR_TALK") % dentist)
	_interactable.interaction_handler = func(_player: Player) -> void:
		talked_to.emit()

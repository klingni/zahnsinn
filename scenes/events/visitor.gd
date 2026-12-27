class_name Visitor
extends StaticBody3D
## Ein Zahnarzt, der persönlich im Labor vorbeischaut. Spricht der Spieler
## ihn an, meldet er `talked_to`; den Rest entscheidet das Ereignis-System.

signal talked_to

var practice: PracticeData

## Hemdfarbe unter dem weißen Kittel.
const SHIRT_COLOR: Color = Color(0.36, 0.63, 0.9)

@onready var _figure: PersonFigure = $Figure
@onready var _label: Label3D = $NameLabel
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	var dentist: String = tr(practice.dentist_name) if practice != null else ""
	_label.text = dentist
	_figure.build(PersonFigure.Outfit.DENTIST, SHIRT_COLOR, dentist)
	_interactable.display_name = practice.display_name if practice != null else ""
	_interactable.prompt_provider = func(_player: Player) -> String:
		return tr("PROMPT_ACTION") % (tr("VISITOR_TALK") % dentist)
	_interactable.interaction_handler = func(_player: Player) -> void:
		talked_to.emit()

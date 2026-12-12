class_name Interactable
extends Node
## Komponente für alles, womit der Spieler interagieren kann.
##
## Wird als Kind-Node mit dem Namen „Interactable“ an einen `CollisionObject3D`
## gehängt. Der Besitzer setzt die Callbacks in seinem `_ready()`:
##   prompt_provider: func(player: Player) -> String
##   interaction_handler: func(player: Player) -> void

const NODE_NAME: StringName = &"Interactable"

## Übersetzungsschlüssel des angezeigten Namens.
var display_name: String = ""
## Übersetzungsschlüssel des Infotexts „So ist das in echt“ (leer = keiner).
var info_text: String = ""
var prompt_provider: Callable = Callable()
var interaction_handler: Callable = Callable()


func get_prompt(player: Player) -> String:
	if not prompt_provider.is_valid():
		return ""
	var prompt: String = prompt_provider.call(player)
	return prompt


func interact(player: Player) -> void:
	if interaction_handler.is_valid():
		interaction_handler.call(player)


func has_info() -> bool:
	return not info_text.is_empty()


## Sucht die Interactable-Komponente eines Kollisionsobjekts.
static func find_on(collider: Object) -> Interactable:
	var node: Node = collider as Node
	if node == null:
		return null
	return node.get_node_or_null(NodePath(NODE_NAME)) as Interactable

class_name UpgradeGate
extends Node3D
## Blendet einen Bauteil-Zweig (z. B. Nebenraum oder die Wand davor) je nach
## gekauftem Ausbau ein oder aus – samt Kollision.
##
## Stationen gehören nicht hier hinein: Sie regeln das über `Station.required_upgrade`.

@export var required_upgrade: UpgradeData
## Umgekehrt: sichtbar, solange der Ausbau NICHT gekauft ist (z. B. Wand vor dem Durchbruch).
@export var hide_when_owned: bool = false

var _collision_layers: Dictionary[CollisionObject3D, int] = {}


func _ready() -> void:
	for body: Node in find_children("*", "CollisionObject3D", true, false):
		var collision_object: CollisionObject3D = body as CollisionObject3D
		_collision_layers[collision_object] = collision_object.collision_layer
	EventBus.upgrades_changed.connect(_apply)
	_apply()


func is_active() -> bool:
	var owned: bool = required_upgrade == null or GameState.has_upgrade(required_upgrade.id)
	return owned != hide_when_owned


func _apply() -> void:
	var active: bool = is_active()
	visible = active
	for collision_object: CollisionObject3D in _collision_layers:
		collision_object.collision_layer = _collision_layers[collision_object] if active else 0

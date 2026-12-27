class_name LabNavigation
extends NavigationRegion3D
## Navigationsnetz für die Mitarbeiter. Wird zur Laufzeit aus Boden, Wänden
## und Stationen gebacken – und neu, sobald ein Ausbau Stationen oder Räume
## hinzufügt. Im Web gibt es keine Threads, daher wird synchron gebacken.

const SOURCE_GROUP: StringName = &"navigation_source"

var _bake_pending: bool = false


func _ready() -> void:
	EventBus.upgrades_changed.connect(request_bake)
	request_bake()


## Neu backen, sobald alle Ausbauten im aktuellen Frame angewendet sind.
func request_bake() -> void:
	if _bake_pending:
		return
	_bake_pending = true
	_bake.call_deferred()


func _bake() -> void:
	_bake_pending = false
	# Beim Wechsel vom Hauptmenü ins Spiel ist das alte Labor schon entfernt.
	if not is_inside_tree():
		return
	bake_navigation_mesh(false)

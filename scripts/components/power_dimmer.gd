class_name PowerDimmer
extends Light3D
## Dimmt das Licht bei Stromausfall – so sieht man sofort, dass etwas nicht stimmt.

## Anteil der normalen Helligkeit ohne Strom (Tageslicht durchs Fenster).
@export_range(0.0, 1.0, 0.05) var dimmed_factor: float = 0.35

var _normal_energy: float = 1.0


func _ready() -> void:
	_normal_energy = light_energy
	EventBus.power_changed.connect(_apply)
	_apply(GameState.power_on)


func _apply(is_on: bool) -> void:
	light_energy = _normal_energy if is_on else _normal_energy * dimmed_factor

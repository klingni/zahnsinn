class_name LabLight
extends Light3D
## Licht im Labor: dimmt bei Stromausfall und übernimmt die Schatten-Einstellung.

## Anteil der normalen Helligkeit ohne Strom (Tageslicht durchs Fenster).
@export_range(0.0, 1.0, 0.05) var dimmed_factor: float = 0.35

## Wirft Schatten, wenn sie in den Einstellungen an sind (Deckenlampen: nie, das spart Leistung).
@export var casts_shadow: bool = true

var _normal_energy: float = 1.0


func _ready() -> void:
	_normal_energy = light_energy
	EventBus.power_changed.connect(_apply_power)
	EventBus.settings_changed.connect(_apply_settings)
	_apply_power(GameState.power_on)
	_apply_settings()


func _apply_power(is_on: bool) -> void:
	light_energy = _normal_energy if is_on else _normal_energy * dimmed_factor


func _apply_settings() -> void:
	shadow_enabled = casts_shadow and Settings.shadows

class_name SwayingCamera
extends Camera3D
## Kamera, die langsam hin und her schwenkt (Hintergrund des Hauptmenüs).

@export var angle_degrees: float = 4.0
@export var seconds_per_sway: float = 18.0

var _start_rotation: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_start_rotation = rotation.y


func _process(delta: float) -> void:
	_time += delta
	rotation.y = _start_rotation + sin(_time * TAU / seconds_per_sway) * deg_to_rad(angle_degrees)

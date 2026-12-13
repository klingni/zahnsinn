class_name Minigame
extends Control
## Basis aller Minispiele. Die Spielszene ruft `begin` auf und wartet auf
## `finished` mit einem Ergebnis von 0.0 (schlecht) bis 1.0 (perfekt).

signal finished(score: float)

## Schlüssel im Kontext. Minispiele dürfen Zusatzergebnisse (z. B. die gewählte
## Farbe) in den Kontext schreiben; der Aufrufer liest sie danach aus.
const CONTEXT_ACTUAL_SHADE: String = "actual_shade"
const CONTEXT_SHADE_SCALE: String = "shade_scale"
const CONTEXT_CHOSEN_SHADE: String = "chosen_shade"
const CONTEXT_MATERIAL_COLOR: String = "material_color"

## Platz, den das Minispiel im Fenster braucht.
@export var game_size: Vector2 = Vector2(520, 300)

## Angaben vom Aufrufer, z. B. die gesuchte Zahnfarbe.
var context: Dictionary = {}
var _done: bool = false


func begin(p_context: Dictionary) -> void:
	context = p_context
	custom_minimum_size = game_size
	_start()


## Wird beim Start aufgerufen; hier baut das Minispiel seinen Zustand auf.
func _start() -> void:
	pass


func _finish(score: float) -> void:
	if _done:
		return
	_done = true
	finished.emit(clampf(score, 0.0, 1.0))

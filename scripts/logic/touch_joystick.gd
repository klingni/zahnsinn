class_name TouchJoystick
extends RefCounted
## Schwebender Bildschirm-Joystick – reine Mathematik ohne Szene.
## Der Mittelpunkt liegt dort, wo der Finger aufsetzt; die Auslenkung wird
## auf den Radius begrenzt und als Vektor mit Länge 0–1 ausgegeben.

var radius: float
## Unterhalb dieses Anteils des Radius bleibt die Ausgabe 0 (Zittern des Fingers).
var dead_zone: float
var center: Vector2 = Vector2.ZERO
var knob: Vector2 = Vector2.ZERO
var active: bool = false


func _init(p_radius: float, p_dead_zone: float = 0.15) -> void:
	radius = p_radius
	dead_zone = p_dead_zone


func press(position: Vector2) -> void:
	active = true
	center = position
	knob = position


func drag(position: Vector2) -> void:
	if not active:
		return
	knob = center + (position - center).limit_length(radius)


func release() -> void:
	active = false
	knob = center


## Auslenkung: x nach rechts, y nach unten (wie der Bildschirm), Länge 0–1.
func get_output() -> Vector2:
	if not active:
		return Vector2.ZERO
	var offset: Vector2 = (knob - center) / radius
	if offset.length() < dead_zone:
		return Vector2.ZERO
	# Totzone herausrechnen, damit die Bewegung sanft bei 0 beginnt
	return offset.normalized() * inverse_lerp(dead_zone, 1.0, offset.length())

class_name PourSimulation
extends RefCounted
## Ausgießen auf dem Rüttler – ohne Szene testbar.
##
## Die Abformung hat mehrere Vertiefungen (Zähne), die der Gips von einer Seite
## her nacheinander füllt. Wie schnell er in eine Vertiefung fließen kann,
## bestimmt die Rüttelstärke. Wer schneller nachgießt, als der Gips fließt,
## schließt Luft ein. Zu viel Luft in einer Vertiefung = Blase. Starkes Rütteln
## fließt schnell, entmischt aber den Gips (weichere Oberfläche).

enum Vibration { OFF, MEDIUM, STRONG }

## Füllmenge einer Vertiefung (willkürliche Einheit).
const CAVITY_VOLUME: float = 10.0
## So viel kann pro Sekunde in eine Vertiefung fließen, je Rüttelstärke.
const FLOW_CAPACITY: Array[float] = [3.0, 9.0, 14.0]
## Abzug für Entmischung, je Rüttelstärke.
const SEPARATION_PENALTY: Array[float] = [0.0, 0.0, 0.25]
## Eingeschlossene Luft, ab der eine Blase entsteht.
const AIR_LIMIT: float = 2.5
## Abzug je Blase außerhalb des Stumpfs.
const BUBBLE_PENALTY: float = 0.25

var vibration: Vibration = Vibration.MEDIUM
var fill: Array[float] = []
var air: Array[float] = []
var bubbles: Array[bool] = []
## Index der Vertiefung des präparierten Stumpfs (-1 = keiner, Situationsmodell).
var die_index: int = -1
## Rüttelstärke, die beim Gießen am stärksten war (für die Entmischung).
var _max_vibration_used: Vibration = Vibration.OFF


func _init(cavity_count: int, p_die_index: int = -1) -> void:
	die_index = p_die_index
	for i: int in cavity_count:
		fill.append(0.0)
		air.append(0.0)
		bubbles.append(false)


## Vertiefung, die gerade gefüllt wird (oder -1, wenn alle voll sind).
func get_current_cavity() -> int:
	for i: int in fill.size():
		if fill[i] < CAVITY_VOLUME:
			return i
	return -1


func is_full() -> bool:
	return get_current_cavity() < 0


## `amount` Gips nachgießen. Was nicht nachfließen kann, schließt Luft ein.
func pour(amount: float, delta: float) -> void:
	var index: int = get_current_cavity()
	if index < 0 or amount <= 0.0:
		return
	if vibration > _max_vibration_used:
		_max_vibration_used = vibration
	var capacity: float = FLOW_CAPACITY[vibration] * delta
	var flowing: float = minf(amount, capacity)
	fill[index] = minf(fill[index] + flowing, CAVITY_VOLUME)
	air[index] += maxf(amount - capacity, 0.0)
	if air[index] > AIR_LIMIT:
		bubbles[index] = true


func has_die_bubble() -> bool:
	return die_index >= 0 and bubbles[die_index]


## Ergebnis 0–1: Blasen und nicht gefüllte Vertiefungen kosten Punkte,
## Entmischung durch starkes Rütteln auch.
func get_score() -> float:
	if has_die_bubble():
		return 0.0
	var score: float = 1.0 - SEPARATION_PENALTY[_max_vibration_used]
	for i: int in fill.size():
		if bubbles[i] or fill[i] < CAVITY_VOLUME:
			score -= BUBBLE_PENALTY
	return clampf(score, 0.0, 1.0)

class_name TrimSimulation
extends RefCounted
## Modell am Nasstrimmer trimmen – ohne Szene testbar.
##
## Die Außenkontur des Modells ist rundum in Abschnitte geteilt (Winkel). Jeder
## hat einen Gipsüberstand über der Sollkontur. Die Trimmerscheibe trägt dort
## Gips ab, wo das Modell gerade anliegt. Ziel: Überstände weg, aber nicht über
## die Grenze (Zähne bzw. Umschlagfalte) hinaus.

## Anzahl der Abschnitte rundum.
const SEGMENTS: int = 36
## Breite der Scheibe in Abschnitten links und rechts der Mitte.
const DISC_HALF_WIDTH: int = 2
## Abtrag pro Sekunde in der Scheibenmitte (mm/s).
const GRIND_SPEED: float = 6.0
## Abstand der Grenze nach innen (mm).
const LIMIT_DEPTH: float = 2.0
## Innerhalb dieses Restüberstands gibt es volle Punkte; ab `EXCESS_ZERO` keine.
const EXCESS_TOLERANCE: float = 0.6
const EXCESS_ZERO: float = 4.0
## Glättungsdurchgänge für zufällige Überstände (Gips läuft nicht zackig über).
const SMOOTHING_PASSES: int = 2
## Etwas zu viel weg, aber vor der Grenze: noch brauchbar.
const OVERTRIM_MIN_SCORE: float = 0.5

## Überstand je Abschnitt über der Sollkontur (mm, negativ = zu viel weg).
var excess: Array[float] = []
## Modell angeschliffen bis in die Zähne?
var damaged: Array[bool] = []


func _init(start_excess: Array[float]) -> void:
	assert(start_excess.size() == SEGMENTS)
	excess = start_excess.duplicate()
	for i: int in SEGMENTS:
		damaged.append(false)


## Zufällige, rundlich verlaufende Überstände (zum Spielen).
static func create_random(rng: RandomNumberGenerator, min_mm: float, max_mm: float) -> TrimSimulation:
	var start: Array[float] = []
	for i: int in SEGMENTS:
		start.append(rng.randf_range(min_mm, max_mm))
	for pass_index: int in SMOOTHING_PASSES:
		var smoothed: Array[float] = []
		for i: int in SEGMENTS:
			smoothed.append((start[posmod(i - 1, SEGMENTS)] + start[i] + start[(i + 1) % SEGMENTS]) / 3.0)
		start = smoothed
	return TrimSimulation.new(start)


## Abschnitt, der bei Drehwinkel `angle` (Bogenmaß) an der Scheibe liegt.
static func segment_at(angle: float) -> int:
	return posmod(roundi(angle / TAU * SEGMENTS), SEGMENTS)


## An der Scheibe schleifen; in der Mitte trägt sie am meisten ab.
func grind(angle: float, delta: float) -> void:
	var center: int = segment_at(angle)
	for offset: int in range(-DISC_HALF_WIDTH, DISC_HALF_WIDTH + 1):
		var index: int = posmod(center + offset, SEGMENTS)
		var weight: float = 1.0 - absf(offset) / (DISC_HALF_WIDTH + 1.0)
		excess[index] -= GRIND_SPEED * weight * delta
		if excess[index] < -LIMIT_DEPTH:
			excess[index] = -LIMIT_DEPTH
			damaged[index] = true


func get_segment_score(index: int) -> float:
	if damaged[index]:
		return 0.0
	var rest: float = excess[index]
	if rest < -EXCESS_TOLERANCE:
		# Zu viel weg, aber vor der Grenze
		return lerpf(1.0, OVERTRIM_MIN_SCORE, (-rest - EXCESS_TOLERANCE) / (LIMIT_DEPTH - EXCESS_TOLERANCE))
	return MinigameRules.score_tolerance(rest, 0.0, EXCESS_TOLERANCE, EXCESS_ZERO)


func get_score() -> float:
	var total: float = 0.0
	for i: int in SEGMENTS:
		total += get_segment_score(i)
	return total / SEGMENTS

class_name SawModelRules
extends RefCounted
## Bewertung am Sägemodell: Pinlöcher und Sägeschnitte – ohne Szene testbar.
## Alle Längen in Metern der (vergrößerten) Darstellung.

## Zähne auf dem Zahnbogen; der präparierte Zahn ist ein erster Molar.
const TOOTH_COUNT: int = 14
const DIE_TOOTH: int = 12
## Zwei Pins pro Segment.
const PINS_PER_SEGMENT: int = 2

## Loch: bis zu dieser Abweichung volle Punkte, ab `HOLE_ZERO` keine.
const HOLE_TOLERANCE: float = 0.0015
const HOLE_ZERO: float = 0.008
## Weiter weg vom Zahnbogen wird gar nicht erst gebohrt.
const HOLE_REACH: float = 0.011
## Pin danebengesetzt: Abzug je Versuch.
const PIN_SLIP_PENALTY: float = 0.25

## Schnitt neben der Mitte des Zahnzwischenraums.
const CUT_TOLERANCE: float = 0.0011
const CUT_ZERO: float = 0.0045
## Ab diesem Versatz zum Stumpf hin läuft die Säge in die Präparationsgrenze.
const DIE_LIMIT: float = 0.0032
## Rest über der Platte bzw. Schnitt in die Platte hinein.
const DEPTH_TOLERANCE: float = 0.0016
const DEPTH_ZERO: float = 0.009


## Bogenlage (0–1) der beiden Schnitte links und rechts vom Stumpf.
static func get_cuts() -> Array[float]:
	return [float(DIE_TOOTH) / TOOTH_COUNT, float(DIE_TOOTH + 1) / TOOTH_COUNT]


## Segmente als Bogenabschnitte: großer Rest, Stumpf, Nachbarzahn dahinter.
static func get_segments() -> Array[Vector2]:
	var cuts: Array[float] = get_cuts()
	return [Vector2(0.0, cuts[0]), Vector2(cuts[0], cuts[1]), Vector2(cuts[1], 1.0)]


## Ideale Bogenlage aller Pins, je Segment gleichmäßig verteilt.
static func get_pin_positions() -> Array[float]:
	var positions: Array[float] = []
	for segment: Vector2 in get_segments():
		for i: int in PINS_PER_SEGMENT:
			positions.append(lerpf(segment.x, segment.y, 0.22 + 0.56 * i / (PINS_PER_SEGMENT - 1)))
	return positions


static func score_hole(distance: float) -> float:
	return MinigameRules.score_tolerance(distance, 0.0, HOLE_TOLERANCE, HOLE_ZERO)


static func score_pin(slips: int) -> float:
	return maxf(1.0 - slips * PIN_SLIP_PENALTY, 0.0)


## Läuft dieser Schnitt in den Stumpf? `toward_die` = Versatz in Richtung Stumpf.
static func hits_die(toward_die: float) -> bool:
	return toward_die > DIE_LIMIT


## `depth_error`: positiv = Rest über der Platte, negativ = in die Platte gesägt.
static func score_cut(toward_die: float, depth_error: float) -> float:
	if hits_die(toward_die):
		return 0.0
	return MinigameRules.score_tolerance(toward_die, 0.0, CUT_TOLERANCE, CUT_ZERO) \
		* MinigameRules.score_tolerance(depth_error, 0.0, DEPTH_TOLERANCE, DEPTH_ZERO)

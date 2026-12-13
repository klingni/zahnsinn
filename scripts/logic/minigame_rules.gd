class_name MinigameRules
extends RefCounted
## Bewertung der Minispiele und Fräserverschleiß – ohne Szene testbar.

## Fräser: Ab diesem Verschleiß wird die Oberfläche merklich schlechter.
const TOOL_WEAR_WARNING: float = 0.6
const TOOL_WEAR_MAX: float = 1.0
## Farbnahme: Benachbarte Farbe derselben Gruppe (A2 statt A3) gibt halbe Punkte.
const SHADE_NEIGHBOUR_SCORE: float = 0.5


## Qualitätsabzug für ein Ergebnis 0.0–1.0.
static func get_penalty(score: float, max_penalty: int) -> int:
	return roundi((1.0 - clampf(score, 0.0, 1.0)) * max_penalty)


## Abmessen (Wasser, Pulver, Rührzeit): Volle Punkte innerhalb der Toleranz um
## den Zielwert, danach linear bis 0 bei `zero_at` Abweichung.
static func score_tolerance(value: float, target: float, tolerance: float, zero_at: float) -> float:
	var deviation: float = absf(value - target)
	if deviation <= tolerance:
		return 1.0
	if deviation >= zero_at:
		return 0.0
	return 1.0 - (deviation - tolerance) / (zero_at - tolerance)


## Rührzeit im Vakuum: volle Punkte im empfohlenen Bereich, danach linear bis 0
## bei `zero_after` Sekunden außerhalb.
static func score_range(value: float, low: float, high: float, zero_after: float) -> float:
	var center: float = (low + high) * 0.5
	var half: float = (high - low) * 0.5
	return score_tolerance(value, center, half, half + zero_after)


## Krone in der Ronde platzieren: `clearance` = kleinster Abstand zwischen
## Kronenrand und Rondenrand bzw. schon gefrästen Stellen (negativ = Überlappung).
## Volle Punkte ab `safe_margin`, 0 bei Überlappung.
static func score_nesting(clearance: float, safe_margin: float) -> float:
	if clearance <= 0.0:
		return 0.0
	if clearance >= safe_margin:
		return 1.0
	return clearance / safe_margin


## Farbnahme: exakt = 1, Nachbar in derselben Farbgruppe (A2/A3) = halb, sonst 0.
## `scale` ist die Farbskala in Reihenfolge, z. B. ["A1", "A2", "A3", "A3,5", "B1", "B2"].
static func score_shade(chosen: String, actual: String, scale: PackedStringArray) -> float:
	if chosen == actual:
		return 1.0
	var chosen_index: int = scale.find(chosen)
	var actual_index: int = scale.find(actual)
	if chosen_index < 0 or actual_index < 0 or chosen.left(1) != actual.left(1):
		return 0.0
	return SHADE_NEIGHBOUR_SCORE if absi(chosen_index - actual_index) == 1 else 0.0


## Qualitätsabzug durch einen stumpfen Fräser.
static func get_tool_wear_penalty(wear: float, max_penalty: int) -> int:
	if wear <= TOOL_WEAR_WARNING:
		return 0
	var dullness: float = (minf(wear, TOOL_WEAR_MAX) - TOOL_WEAR_WARNING) / (TOOL_WEAR_MAX - TOOL_WEAR_WARNING)
	return roundi(dullness * max_penalty)

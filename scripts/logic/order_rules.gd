class_name OrderRules
extends RefCounted
## Reine Rechenregeln für Qualität, Bezahlung und Ruf – ohne Szene testbar.

## Qualitätsabzug, wenn der Rohling nicht die bestellte Zahnfarbe hat.
const SHADE_MISMATCH_PENALTY: int = 40

## Qualitätsgrenzen für die Ruf-Bewertung.
const QUALITY_EXCELLENT: int = 90
const QUALITY_ACCEPTABLE: int = 70

## Ruf-Änderungen beim Versand.
const REPUTATION_EXCELLENT: int = 3
const REPUTATION_ACCEPTABLE: int = 1
const REPUTATION_POOR: int = -2
const REPUTATION_LATE: int = -3

const REPUTATION_MIN: int = 0
const REPUTATION_MAX: int = 100


## Qualitätsabzug für die Wahl eines Rohlings.
static func get_material_penalty(order_shade: String, material: MaterialData) -> int:
	if material == null or material.shade != order_shade:
		return SHADE_MISMATCH_PENALTY
	return 0


## Bezahlung durch die Praxis. In Etappe 1 zahlt die Praxis immer den Grundpreis;
## schlechte Qualität und Verspätung wirken sich (noch) nur auf den Ruf aus.
## Reklamationen folgen in Etappe 2.
static func calculate_payment(order_type: OrderTypeData, _quality: int, _is_late: bool) -> int:
	return order_type.base_price


static func calculate_reputation_delta(quality: int, is_late: bool) -> int:
	var delta: int
	if quality >= QUALITY_EXCELLENT:
		delta = REPUTATION_EXCELLENT
	elif quality >= QUALITY_ACCEPTABLE:
		delta = REPUTATION_ACCEPTABLE
	else:
		delta = REPUTATION_POOR
	if is_late:
		delta += REPUTATION_LATE
	return delta


static func clamp_reputation(value: int) -> int:
	return clampi(value, REPUTATION_MIN, REPUTATION_MAX)

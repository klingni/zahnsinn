class_name OrderRules
extends RefCounted
## Reine Rechenregeln für Qualität, Bezahlung, Ruf und Auftragsaufkommen –
## ohne Szene testbar.

## Qualitätsabzug, wenn der Rohling nicht die bestellte Zahnfarbe hat.
const SHADE_MISMATCH_PENALTY: int = 40

## Qualitätsgrenzen für die Ruf-Bewertung.
const QUALITY_EXCELLENT: int = 90
const QUALITY_ACCEPTABLE: int = 70

## Ruf-Änderungen.
const REPUTATION_EXCELLENT: int = 3
const REPUTATION_ACCEPTABLE: int = 1
const REPUTATION_POOR: int = -2
const REPUTATION_DEADLINE_MISSED: int = -3
const REPUTATION_COMPLAINT: int = -3

const REPUTATION_MIN: int = 0
const REPUTATION_MAX: int = 100

## Aufträge pro Tag je Rufstufe: Ab `REPUTATION_TIERS[i]` gelten
## `ORDERS_MIN_BY_TIER[i]` bis `ORDERS_MAX_BY_TIER[i]` Aufträge.
const REPUTATION_TIERS: Array[int] = [0, 40, 60, 80]
const ORDERS_MIN_BY_TIER: Array[int] = [1, 1, 2, 3]
const ORDERS_MAX_BY_TIER: Array[int] = [1, 2, 3, 4]

## Anteil der Eilaufträge: steigt linear mit dem Ruf.
const RUSH_CHANCE_AT_ZERO: float = 0.1
const RUSH_CHANCE_AT_MAX: float = 0.35

const PERCENT: float = 100.0


## Qualitätsabzug für die Wahl eines Rohlings.
static func get_material_penalty(order_shade: String, material: MaterialData) -> int:
	if material == null or material.shade != order_shade:
		return SHADE_MISMATCH_PENALTY
	return 0


## Erster Rohling in der bestellten Zahnfarbe (oder null, wenn keiner passt).
static func find_matching_material(materials: Array[MaterialData], order_shade: String) -> MaterialData:
	for material: MaterialData in materials:
		if material.shade == order_shade:
			return material
	return null


## Bezahlung durch die Praxis: (Grundpreis + Modellkosten bei Abdruck) ×
## Praxisfaktor, plus Eilzuschlag. Neuanfertigungen nach Reklamation sind kostenlos.
static func calculate_payment(
	order_type: OrderTypeData, practice: PracticeData, is_rush: bool, is_remake: bool, is_analog: bool = false
) -> int:
	if is_remake:
		return 0
	var base: int = order_type.base_price + (order_type.analog_surcharge if is_analog else 0)
	var price: float = base * practice.price_factor
	if is_rush:
		price *= 1.0 + order_type.rush_surcharge_percent / PERCENT
	return roundi(price)


## Ruf-Änderung beim Versand – hängt nur von der Qualität ab.
## (Verspätung wird schon beim Verstreichen des Termins verbucht.)
static func calculate_reputation_delta(quality: int) -> int:
	if quality >= QUALITY_EXCELLENT:
		return REPUTATION_EXCELLENT
	if quality >= QUALITY_ACCEPTABLE:
		return REPUTATION_ACCEPTABLE
	return REPUTATION_POOR


## Reklamiert die Praxis die Arbeit (kostenlose Neuanfertigung)?
static func needs_remake(quality: int) -> bool:
	return quality < QUALITY_ACCEPTABLE


static func clamp_reputation(value: int) -> int:
	return clampi(value, REPUTATION_MIN, REPUTATION_MAX)


## Minimale und maximale Anzahl neuer Aufträge pro Tag beim gegebenen Ruf.
static func get_order_count_range(reputation: int) -> Vector2i:
	var tier: int = 0
	for i: int in REPUTATION_TIERS.size():
		if reputation >= REPUTATION_TIERS[i]:
			tier = i
	return Vector2i(ORDERS_MIN_BY_TIER[tier], ORDERS_MAX_BY_TIER[tier])


static func get_rush_chance(reputation: int) -> float:
	var t: float = clampf(float(reputation) / REPUTATION_MAX, 0.0, 1.0)
	return lerpf(RUSH_CHANCE_AT_ZERO, RUSH_CHANCE_AT_MAX, t)

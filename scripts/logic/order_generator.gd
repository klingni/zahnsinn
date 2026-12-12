class_name OrderGenerator
extends RefCounted
## Erzeugt Aufträge für einen Tag – ohne Szene testbar (Zufall über `rng`).
##
## Normale Aufträge kommen morgens per Mail und sind am nächsten Tag fällig.
## Eilaufträge kommen am Vormittag per Telefon und müssen noch am selben
## Tag raus. Der Ruf bestimmt Anzahl, Eilanteil und welche Praxen bestellen.

const NORMAL_ARRIVAL_MINUTE: int = 7 * 60
## Liefertermine normaler Aufträge (am Folgetag).
const NORMAL_DEADLINE_CHOICES: Array[int] = [11 * 60, 12 * 60, 14 * 60, 15 * 60]
const NORMAL_DEADLINE_DAYS: int = 1
const RUSH_ARRIVAL_EARLIEST: int = 8 * 60
const RUSH_ARRIVAL_LATEST: int = 10 * 60 + 30
## Eingang von Eilaufträgen auf diese Minutenzahl gerundet.
const RUSH_ARRIVAL_STEP: int = 15
const RUSH_DEADLINE_MINUTE: int = 16 * 60
const REMAKE_DEADLINE_MINUTE: int = 14 * 60
const REMAKE_DEADLINE_DAYS: int = 1
## Zähne nach FDI-Schema, für die vollanatomische Zirkonkronen typisch sind
## (Prämolaren und Molaren).
const TEETH: Array[int] = [14, 15, 16, 17, 24, 25, 26, 27, 34, 35, 36, 37, 44, 45, 46, 47]

var rng: RandomNumberGenerator
var content: ContentData


func _init(p_content: ContentData, p_rng: RandomNumberGenerator) -> void:
	content = p_content
	rng = p_rng


## Alle Aufträge eines Tages (IDs vergibt der Aufrufer).
func generate_day(day: int, reputation: int) -> Array[Order]:
	var count_range: Vector2i = OrderRules.get_order_count_range(reputation)
	var count: int = rng.randi_range(count_range.x, count_range.y)
	var rush_chance: float = OrderRules.get_rush_chance(reputation)
	var orders: Array[Order] = []
	for i: int in count:
		orders.append(create_order(day, reputation, rng.randf() < rush_chance))
	return orders


func create_order(day: int, reputation: int, is_rush: bool) -> Order:
	var order: Order = Order.new()
	order.order_type = content.order_types[0]
	order.practice = pick_practice(reputation)
	order.tooth = TEETH[rng.randi_range(0, TEETH.size() - 1)]
	order.shade = pick_shade(order.order_type)
	order.is_rush = is_rush
	order.status = Order.Status.SCHEDULED
	if is_rush:
		@warning_ignore("integer_division")
		var steps: int = (RUSH_ARRIVAL_LATEST - RUSH_ARRIVAL_EARLIEST) / RUSH_ARRIVAL_STEP
		var arrival_minute: int = RUSH_ARRIVAL_EARLIEST + rng.randi_range(0, steps) * RUSH_ARRIVAL_STEP
		order.arrival = GameClock.to_absolute_minute(day, arrival_minute)
		order.deadline = GameClock.to_absolute_minute(day, RUSH_DEADLINE_MINUTE)
	else:
		order.arrival = GameClock.to_absolute_minute(day, NORMAL_ARRIVAL_MINUTE)
		var deadline_minute: int = NORMAL_DEADLINE_CHOICES[rng.randi_range(0, NORMAL_DEADLINE_CHOICES.size() - 1)]
		order.deadline = GameClock.to_absolute_minute(day + NORMAL_DEADLINE_DAYS, deadline_minute)
	return order


## Kostenlose Neuanfertigung nach einer Reklamation – geht sofort ein.
func create_remake(original: Order, day: int, arrival_minute: int) -> Order:
	var order: Order = Order.new()
	order.order_type = original.order_type
	order.practice = original.practice
	order.tooth = original.tooth
	order.shade = original.shade
	order.is_remake = true
	order.status = Order.Status.SCHEDULED
	order.arrival = GameClock.to_absolute_minute(day, arrival_minute)
	order.deadline = GameClock.to_absolute_minute(day + REMAKE_DEADLINE_DAYS, REMAKE_DEADLINE_MINUTE)
	return order


## Zufällige Praxis unter denen, die beim aktuellen Ruf bestellen.
func pick_practice(reputation: int) -> PracticeData:
	var eligible: Array[PracticeData] = []
	for practice: PracticeData in content.practices:
		if reputation >= practice.min_reputation:
			eligible.append(practice)
	if eligible.is_empty():
		eligible = content.practices
	return eligible[rng.randi_range(0, eligible.size() - 1)]


## Zahnfarbe nach den Gewichten des Auftragstyps (ohne Gewichte: gleichverteilt).
func pick_shade(order_type: OrderTypeData) -> String:
	var weights: Dictionary[String, int] = order_type.shade_weights
	if weights.is_empty():
		var shades: PackedStringArray = content.get_available_shades()
		return shades[rng.randi_range(0, shades.size() - 1)]
	var total: int = 0
	for weight: int in weights.values():
		total += weight
	var roll: int = rng.randi_range(1, total)
	for shade: String in weights.keys():
		roll -= weights[shade]
		if roll <= 0:
			return shade
	return weights.keys()[0]

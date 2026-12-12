extends Node
## Hält den globalen Spielstand: Geld, Ruf, aktueller Tag und die
## Kennzahlen des laufenden Tages.
##
## Bucht Einnahmen und Kosten, indem es auf Signale des `EventBus` hört.

const START_MONEY: int = 2000
const START_REPUTATION: int = 50
const FIRST_DAY: int = 1

var money: int = START_MONEY
var reputation: int = START_REPUTATION
var day: int = FIRST_DAY
var day_stats: DayStats = DayStats.new(FIRST_DAY, START_REPUTATION)


func _ready() -> void:
	EventBus.day_started.connect(_on_day_started)
	EventBus.order_completed.connect(_on_order_completed)
	EventBus.material_used.connect(_on_material_used)


func advance_day() -> void:
	day += 1


func add_money(amount: int) -> void:
	money += amount
	EventBus.money_changed.emit(money)


func change_reputation(delta: int) -> void:
	reputation = OrderRules.clamp_reputation(reputation + delta)
	day_stats.reputation_end = reputation
	EventBus.reputation_changed.emit(reputation)


func _on_day_started(p_day: int) -> void:
	day = p_day
	day_stats = DayStats.new(p_day, reputation)


func _on_order_completed(_order_id: int, payment: int, reputation_delta: int, is_late: bool) -> void:
	day_stats.orders_completed += 1
	if is_late:
		day_stats.orders_late += 1
	day_stats.revenue += payment
	add_money(payment)
	change_reputation(reputation_delta)


func _on_material_used(material: MaterialData) -> void:
	day_stats.material_costs += material.cost_per_unit
	add_money(-material.cost_per_unit)

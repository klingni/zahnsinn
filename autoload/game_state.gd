extends Node
## Hält den globalen Spielstand: Geld, Ruf, aktueller Tag, gekaufte Ausbauten
## und die Kennzahlen des laufenden Tages.
##
## Bucht Einnahmen und Kosten, indem es auf Signale des `EventBus` hört.

const CONTENT: ContentData = preload("res://data/content.tres")
const START_MONEY: int = 2000
const START_REPUTATION: int = 50
const FIRST_DAY: int = 1

var money: int = START_MONEY
var reputation: int = START_REPUTATION
var day: int = FIRST_DAY
var day_stats: DayStats = DayStats.new(FIRST_DAY, START_REPUTATION)
var owned_upgrade_ids: Array[StringName] = []


func _ready() -> void:
	EventBus.day_started.connect(_on_day_started)
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.order_completed.connect(_on_order_completed)
	EventBus.order_deadline_missed.connect(_on_order_deadline_missed)
	EventBus.order_complaint.connect(_on_order_complaint)
	EventBus.material_used.connect(_on_material_used)
	EventBus.power_consumed.connect(_on_power_consumed)


## Neues Spiel: alles auf Anfang.
func reset() -> void:
	money = START_MONEY
	reputation = START_REPUTATION
	day = FIRST_DAY
	day_stats = DayStats.new(FIRST_DAY, START_REPUTATION)
	owned_upgrade_ids.clear()
	EventBus.money_changed.emit(money)
	EventBus.reputation_changed.emit(reputation)
	EventBus.upgrades_changed.emit()


func advance_day() -> void:
	day += 1


func add_money(amount: int) -> void:
	money += amount
	EventBus.money_changed.emit(money)


func change_reputation(delta: int) -> void:
	reputation = OrderRules.clamp_reputation(reputation + delta)
	day_stats.reputation_end = reputation
	EventBus.reputation_changed.emit(reputation)


# --- Ausbau ---

func has_upgrade(upgrade_id: StringName) -> bool:
	return owned_upgrade_ids.has(upgrade_id)


func can_buy_upgrade(upgrade: UpgradeData) -> bool:
	return UpgradeRules.can_buy(upgrade, money, owned_upgrade_ids)


func buy_upgrade(upgrade: UpgradeData) -> bool:
	if not can_buy_upgrade(upgrade):
		return false
	owned_upgrade_ids.append(upgrade.id)
	add_money(-upgrade.price)
	EventBus.upgrades_changed.emit()
	return true


func get_owned_upgrades() -> Array[UpgradeData]:
	var result: Array[UpgradeData] = []
	for upgrade_id: StringName in owned_upgrade_ids:
		var upgrade: UpgradeData = CONTENT.find_upgrade(upgrade_id)
		if upgrade != null:
			result.append(upgrade)
	return result


func get_available_materials() -> Array[MaterialData]:
	return CONTENT.get_available_materials(owned_upgrade_ids)


# --- Speichern ---

func to_dict() -> Dictionary:
	var upgrade_names: Array[String] = []
	for upgrade_id: StringName in owned_upgrade_ids:
		upgrade_names.append(String(upgrade_id))
	return {"money": money, "reputation": reputation, "day": day, "upgrades": upgrade_names}


func from_dict(data: Dictionary) -> void:
	money = int(data.get("money", START_MONEY))
	reputation = OrderRules.clamp_reputation(int(data.get("reputation", START_REPUTATION)))
	day = maxi(int(data.get("day", FIRST_DAY)), FIRST_DAY)
	day_stats = DayStats.new(day, reputation)
	owned_upgrade_ids.clear()
	var upgrade_names: Array = data.get("upgrades", []) as Array
	for upgrade_name: Variant in upgrade_names:
		var upgrade_id: StringName = StringName(str(upgrade_name))
		if CONTENT.find_upgrade(upgrade_id) != null and not owned_upgrade_ids.has(upgrade_id):
			owned_upgrade_ids.append(upgrade_id)
	EventBus.money_changed.emit(money)
	EventBus.reputation_changed.emit(reputation)
	EventBus.upgrades_changed.emit()


# --- Buchungen ---

func _on_day_started(p_day: int) -> void:
	day = p_day
	day_stats = DayStats.new(p_day, reputation)


## Laufende Kosten werden am Tagesende abgerechnet.
func _on_day_ended(_day: int) -> void:
	day_stats.rent = CONTENT.rent_per_day
	add_money(-(day_stats.rent + day_stats.get_electricity_costs()))


func _on_order_completed(_order_id: int, payment: int, reputation_delta: int, is_late: bool) -> void:
	day_stats.orders_completed += 1
	if is_late:
		day_stats.orders_late += 1
	day_stats.revenue += payment
	add_money(payment)
	change_reputation(reputation_delta)


func _on_order_deadline_missed(_order_id: int, reputation_delta: int) -> void:
	change_reputation(reputation_delta)


func _on_order_complaint(_order_id: int, reputation_delta: int) -> void:
	day_stats.complaints += 1
	change_reputation(reputation_delta)


func _on_material_used(material: MaterialData) -> void:
	day_stats.material_costs += material.cost_per_unit
	add_money(-material.cost_per_unit)


func _on_power_consumed(euros: float) -> void:
	day_stats.electricity_costs += euros

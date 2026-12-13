extends Node
## Hält den globalen Spielstand: Geld, Ruf, aktueller Tag, gekaufte Ausbauten,
## Mitarbeiter und die Kennzahlen des laufenden Tages.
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
var staff: Array[StaffMember] = []
## Strom im Labor (Stromausfall = false). Wird nicht gespeichert, sondern vom
## Ereignis-System wiederhergestellt.
var power_on: bool = true
## Zahnfarben, deren Rohlinge gerade nicht lieferbar sind.
var delayed_shades: PackedStringArray = PackedStringArray()
## Minispiele an den Stationen (im Pausenmenü abschaltbar).
var minigames_enabled: bool = true
## Aktueller Schritt der Anleitung (TutorialProgress.FINISHED = keine Anleitung).
var tutorial_step: int = TutorialProgress.FINISHED
## Auftrag, an dem die Anleitung entlangführt (0 = noch keiner).
var tutorial_order_id: int = 0
var _next_staff_id: int = 1


func _ready() -> void:
	EventBus.day_started.connect(_on_day_started)
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.order_completed.connect(_on_order_completed)
	EventBus.order_deadline_missed.connect(_on_order_deadline_missed)
	EventBus.order_complaint.connect(_on_order_complaint)
	EventBus.material_used.connect(_on_material_used)
	EventBus.power_consumed.connect(_on_power_consumed)
	EventBus.expense_incurred.connect(_on_expense_incurred)


## Neues Spiel: alles auf Anfang, wahlweise mit geführtem ersten Tag.
func reset(with_tutorial: bool = false) -> void:
	tutorial_step = 0 if with_tutorial else TutorialProgress.FINISHED
	tutorial_order_id = 0
	money = START_MONEY
	reputation = START_REPUTATION
	day = FIRST_DAY
	day_stats = DayStats.new(FIRST_DAY, START_REPUTATION)
	owned_upgrade_ids.clear()
	staff.clear()
	_next_staff_id = 1
	set_power(true)
	clear_delayed_shades()
	EventBus.money_changed.emit(money)
	EventBus.reputation_changed.emit(reputation)
	EventBus.upgrades_changed.emit()
	EventBus.staff_changed.emit()


## Läuft die Anleitung gerade?
func is_tutorial_active() -> bool:
	return tutorial_step != TutorialProgress.FINISHED


func set_tutorial_step(step: int) -> void:
	if tutorial_step == step:
		return
	tutorial_step = step
	EventBus.tutorial_changed.emit()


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


## Rohlinge, die gekauft und gerade lieferbar sind.
func get_available_materials() -> Array[MaterialData]:
	var result: Array[MaterialData] = []
	for material: MaterialData in CONTENT.get_available_materials(owned_upgrade_ids):
		if not delayed_shades.has(material.shade):
			result.append(material)
	return result


# --- Ereignisse ---

func set_power(is_on: bool) -> void:
	if power_on == is_on:
		return
	power_on = is_on
	EventBus.power_changed.emit(is_on)


func set_shade_delayed(shade: String, delayed: bool) -> void:
	if delayed == delayed_shades.has(shade):
		return
	if delayed:
		delayed_shades.append(shade)
	else:
		delayed_shades.remove_at(delayed_shades.find(shade))
	EventBus.materials_changed.emit()


func clear_delayed_shades() -> void:
	if delayed_shades.is_empty():
		return
	delayed_shades.clear()
	EventBus.materials_changed.emit()


func is_upgrade_unlocked(upgrade: UpgradeData) -> bool:
	return UpgradeRules.is_unlocked(upgrade, owned_upgrade_ids)


# --- Personal ---

func can_hire() -> bool:
	return staff.size() < CONTENT.max_staff


## Stellt einen Mitarbeiter ein. Bezahlt wird am Ende jedes Arbeitstags.
func hire(employee_type: EmployeeTypeData) -> StaffMember:
	if not can_hire():
		return null
	var member: StaffMember = StaffMember.new(_next_staff_id, employee_type, _pick_name(employee_type))
	_next_staff_id += 1
	staff.append(member)
	EventBus.staff_changed.emit()
	return member


func fire(member: StaffMember) -> void:
	if staff.has(member):
		staff.erase(member)
		EventBus.staff_changed.emit()


func get_daily_salaries() -> int:
	var total: int = 0
	for member: StaffMember in staff:
		total += member.employee_type.salary_per_day
	return total


## Ein Vorname aus dem Pool, der im Labor noch nicht vergeben ist.
func _pick_name(employee_type: EmployeeTypeData) -> String:
	var taken: PackedStringArray = PackedStringArray()
	for member: StaffMember in staff:
		taken.append(member.display_name)
	var free_names: PackedStringArray = PackedStringArray()
	for candidate: String in employee_type.name_pool:
		if not taken.has(candidate):
			free_names.append(candidate)
	if free_names.is_empty():
		return tr(employee_type.display_name) + " " + str(_next_staff_id)
	return free_names[randi() % free_names.size()]


# --- Speichern ---

func to_dict() -> Dictionary:
	var upgrade_names: Array[String] = []
	for upgrade_id: StringName in owned_upgrade_ids:
		upgrade_names.append(String(upgrade_id))
	var staff_data: Array[Dictionary] = []
	for member: StaffMember in staff:
		staff_data.append(member.to_dict())
	return {
		"money": money, "reputation": reputation, "day": day, "upgrades": upgrade_names,
		"staff": staff_data, "next_staff_id": _next_staff_id, "minigames": minigames_enabled,
		"tutorial_step": tutorial_step, "tutorial_order": tutorial_order_id,
	}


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
	staff.clear()
	_next_staff_id = 1
	for entry: Variant in data.get("staff", []) as Array:
		if not entry is Dictionary:
			continue
		var member: StaffMember = StaffMember.from_dict(entry as Dictionary, CONTENT)
		if member != null:
			staff.append(member)
			_next_staff_id = maxi(_next_staff_id, member.id + 1)
	_next_staff_id = maxi(_next_staff_id, int(data.get("next_staff_id", 1)))
	minigames_enabled = bool(data.get("minigames", true))
	tutorial_step = int(data.get("tutorial_step", TutorialProgress.FINISHED))
	tutorial_order_id = int(data.get("tutorial_order", 0))
	EventBus.money_changed.emit(money)
	EventBus.reputation_changed.emit(reputation)
	EventBus.upgrades_changed.emit()
	EventBus.staff_changed.emit()


# --- Buchungen ---

func _on_day_started(p_day: int) -> void:
	day = p_day
	day_stats = DayStats.new(p_day, reputation)


## Laufende Kosten werden am Tagesende abgerechnet.
func _on_day_ended(_day: int) -> void:
	day_stats.rent = CONTENT.rent_per_day
	day_stats.salaries = get_daily_salaries()
	add_money(-(day_stats.rent + day_stats.salaries + day_stats.get_electricity_costs()))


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


func _on_expense_incurred(euros: int) -> void:
	day_stats.tool_costs += euros
	add_money(-euros)


func _on_power_consumed(euros: float) -> void:
	day_stats.electricity_costs += euros

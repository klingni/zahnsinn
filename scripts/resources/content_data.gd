class_name ContentData
extends Resource
## Sammelt alle Spielinhalte, damit Systeme sie an einer Stelle finden.

@export var order_types: Array[OrderTypeData] = []
@export var materials: Array[MaterialData] = []
@export var practices: Array[PracticeData] = []
@export var upgrades: Array[UpgradeData] = []
@export var employee_types: Array[EmployeeTypeData] = []
## Höchstzahl gleichzeitig angestellter Mitarbeiter.
@export_range(0, 20) var max_staff: int = 0
## Zufallsereignisse und die Wahrscheinlichkeit, dass an einem Tag eines passiert.
@export var random_events: Array[RandomEventData] = []
@export_range(0.0, 1.0, 0.05) var daily_event_chance: float = 0.0
## Geführter erster Arbeitstag.
@export var tutorial: TutorialData
## Miete pro Arbeitstag in Euro.
@export_range(0, 10000, 1, "suffix:€") var rent_per_day: int = 0


## Rohlinge, die mit den gekauften Ausbauten verfügbar sind.
func get_available_materials(owned_upgrade_ids: Array[StringName]) -> Array[MaterialData]:
	var locked: Array[MaterialData] = []
	for upgrade: UpgradeData in upgrades:
		if not owned_upgrade_ids.has(upgrade.id):
			locked.append_array(upgrade.unlocks_materials)
	var result: Array[MaterialData] = []
	for material: MaterialData in materials:
		if not locked.has(material):
			result.append(material)
	return result


## Alle Zahnfarben, für die es (irgendeinen) Rohling gibt.
func get_available_shades() -> PackedStringArray:
	var shades: PackedStringArray = PackedStringArray()
	for material: MaterialData in materials:
		if not shades.has(material.shade):
			shades.append(material.shade)
	return shades


func find_order_type(type_id: StringName) -> OrderTypeData:
	for item: OrderTypeData in order_types:
		if item.id == type_id:
			return item
	return null


func find_material(material_id: StringName) -> MaterialData:
	for item: MaterialData in materials:
		if item.id == material_id:
			return item
	return null


func find_practice(practice_id: StringName) -> PracticeData:
	for item: PracticeData in practices:
		if item.id == practice_id:
			return item
	return null


func find_upgrade(upgrade_id: StringName) -> UpgradeData:
	for item: UpgradeData in upgrades:
		if item.id == upgrade_id:
			return item
	return null


func find_employee_type(type_id: StringName) -> EmployeeTypeData:
	for item: EmployeeTypeData in employee_types:
		if item.id == type_id:
			return item
	return null

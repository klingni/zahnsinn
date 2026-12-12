extends GutTest
## Ausbauten: Stationswerte, Rohling-Lager, Kaufbarkeit.

const CONTENT: ContentData = preload("res://data/content.tres")
const SINTERING: StationData = preload("res://data/stations/sintering.tres")
const CAD: StationData = preload("res://data/stations/cad.tres")
const SINTER_SPEED: UpgradeData = preload("res://data/upgrades/sinter_speed.tres")
const SINTER_CAPACITY: UpgradeData = preload("res://data/upgrades/sinter_capacity.tres")
const BLANK_STORAGE: UpgradeData = preload("res://data/upgrades/blank_storage.tres")


func test_no_upgrades_returns_base() -> void:
	var owned: Array[UpgradeData] = []
	assert_eq(UpgradeRules.apply_to_station(SINTERING, owned), SINTERING)


func test_speed_and_capacity_apply_to_target_only() -> void:
	var owned: Array[UpgradeData] = [SINTER_SPEED, SINTER_CAPACITY]
	var result: StationData = UpgradeRules.apply_to_station(SINTERING, owned)
	assert_almost_eq(result.machine_minutes, SINTERING.machine_minutes * SINTER_SPEED.machine_speed_factor, 0.01)
	assert_eq(result.capacity, SINTERING.capacity + SINTER_CAPACITY.capacity_bonus)
	assert_eq(UpgradeRules.apply_to_station(CAD, owned), CAD, "CAD bleibt unverändert")


func test_base_resource_is_not_modified() -> void:
	var before: float = SINTERING.machine_minutes
	var owned: Array[UpgradeData] = [SINTER_SPEED]
	UpgradeRules.apply_to_station(SINTERING, owned)
	assert_eq(SINTERING.machine_minutes, before)


func test_blank_storage_unlocks_shades() -> void:
	var none: Array[StringName] = []
	var with_storage: Array[StringName] = [BLANK_STORAGE.id]
	var basic: Array[MaterialData] = CONTENT.get_available_materials(none)
	var extended: Array[MaterialData] = CONTENT.get_available_materials(with_storage)
	for material: MaterialData in BLANK_STORAGE.unlocks_materials:
		assert_false(basic.has(material))
		assert_true(extended.has(material))
	assert_eq(extended.size(), CONTENT.materials.size())


func test_can_buy() -> void:
	var none: Array[StringName] = []
	var owned: Array[StringName] = [SINTER_SPEED.id]
	assert_true(UpgradeRules.can_buy(SINTER_SPEED, SINTER_SPEED.price, none))
	assert_false(UpgradeRules.can_buy(SINTER_SPEED, SINTER_SPEED.price - 1, none), "Zu wenig Geld")
	assert_false(UpgradeRules.can_buy(SINTER_SPEED, 100000, owned), "Schon gekauft")


func test_magazine_turns_mill_into_automatic_sequential_machine() -> void:
	var milling: StationData = load("res://data/stations/milling.tres") as StationData
	var owned: Array[UpgradeData] = [CONTENT.find_upgrade(&"mill_magazine")]
	var result: StationData = UpgradeRules.apply_to_station(milling, owned)
	assert_eq(result.manual_minutes, 0.0)
	assert_true(result.sequential)
	assert_true(result.auto_select_material)
	assert_eq(result.capacity, 6)


func test_auto_intake_accepts_orders_by_itself() -> void:
	var intake: StationData = load("res://data/stations/intake.tres") as StationData
	var owned: Array[UpgradeData] = [CONTENT.find_upgrade(&"auto_intake")]
	var result: StationData = UpgradeRules.apply_to_station(intake, owned)
	assert_true(result.auto_accept_orders)
	assert_eq(result.manual_minutes, 0.0)
	assert_eq(result.capacity, 4)


func test_annex_places_require_annex() -> void:
	var annex_cad: UpgradeData = CONTENT.find_upgrade(&"annex_cad")
	var none: Array[StringName] = []
	assert_false(UpgradeRules.can_buy(annex_cad, 100000, none), "Erst den Nebenraum kaufen")
	var with_annex: Array[StringName] = [&"annex"]
	assert_true(UpgradeRules.can_buy(annex_cad, 100000, with_annex))

extends GameSceneTest
## Analoger Weg: Abdruck → Gipsmodell → Sägemodell → Laborscan → weiter digital.

const STONE: MaterialData = preload("res://data/materials/die_stone.tres")
const SPLINT: OrderTypeData = preload("res://data/order_types/splint.tres")
const PRINTER: UpgradeData = preload("res://data/upgrades/printer.tres")


func test_impression_becomes_scan() -> void:
	var order: Order = add_waiting_order("A2", false, null, true)
	var money_before: int = GameState.money
	take_scan()
	assert_eq(player.held.state, Workpiece.State.IMPRESSION, "Statt Scan kommt ein Abdruck")
	assert_true(player.held.is_analog)

	station("CadStation").interact(player)
	assert_true(player.is_holding(), "Ein Abdruck lässt sich nicht konstruieren")

	process_held_at(station("PlasterStation"))
	assert_eq(player.held.state, Workpiece.State.CAST)
	assert_eq(money_before - GameState.money, STONE.cost_per_unit, "Gips wird berechnet")
	process_held_at(station("ModelStation"))
	assert_eq(player.held.state, Workpiece.State.DIE_MODEL)
	process_held_at(station("LabScannerStation"))
	assert_eq(player.held.state, Workpiece.State.SCAN)

	process_held_at(station("CadStation"))
	assert_eq(player.held.state, Workpiece.State.DESIGN)
	assert_eq(order.workpiece_state, Workpiece.State.DESIGN)


func test_plaster_sets_without_operator() -> void:
	add_waiting_order("A2", false, null, true)
	take_scan()
	var plaster: Station = station("PlasterStation")
	var step: StationData = plaster.processor.get_step_for(player.held)
	plaster.interact(player)
	work_at_without_taking(plaster, step.manual_minutes)
	assert_false(plaster.processor.is_operator_needed(), "Abbinden braucht niemanden")
	EventBus.time_advanced.emit(step.machine_minutes)
	assert_true(plaster.processor.has_finished_job())


func test_analog_splint_skips_die_model() -> void:
	GameState.add_money(PRINTER.price)
	GameState.buy_upgrade(PRINTER)
	add_waiting_order("", false, SPLINT, true)
	take_scan()
	process_held_at(station("PlasterStation"))
	station("ModelStation").interact(player)
	assert_true(player.is_holding(), "Für eine Schiene wird kein Sägemodell gebraucht")
	process_held_at(station("LabScannerStation"))
	assert_eq(player.held.state, Workpiece.State.SCAN)


func work_at_without_taking(target: Station, minutes: float) -> void:
	target._on_operator_zone_body_entered(player)
	EventBus.time_advanced.emit(minutes)
	target._on_operator_zone_body_exited(player)

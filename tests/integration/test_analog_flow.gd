extends GameSceneTest
## Analoger Weg: Abdruck → desinfizieren → ausgießen → trimmen → Sägemodell
## → Laborscan → weiter digital.

const STONE: MaterialData = preload("res://data/materials/die_stone.tres")
const HARD_STONE: MaterialData = preload("res://data/materials/hard_stone.tres")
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

	station("PlasterStation").interact(player)
	assert_true(player.is_holding(), "Erst desinfizieren, dann ausgießen")
	process_held_at(station("DisinfectionStation"))
	assert_eq(player.held.state, Workpiece.State.DISINFECTED)
	station("PlasterStation").interact(player)
	assert_true(player.is_holding(), "Beim Sägemodell kommt das Pinnen vor dem Ausgießen")
	process_held_at(station("ModelStation"))
	assert_eq(player.held.state, Workpiece.State.PINNED)
	process_held_at(station("PlasterStation"))
	assert_eq(player.held.state, Workpiece.State.CAST)
	assert_eq(money_before - GameState.money, STONE.cost_per_unit + HARD_STONE.cost_per_unit,
		"Superhartgips und Hartgips für den Gegenkiefer werden berechnet")
	process_held_at(station("TrimmerStation"))
	assert_eq(player.held.state, Workpiece.State.TRIMMED)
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
	process_held_at(station("DisinfectionStation"))
	process_held_at(station("ModelStation"))
	var plaster: Station = station("PlasterStation")
	var step: StationData = plaster.processor.get_step_for(player.held)
	plaster.interact(player)
	finish_minigame()
	assert_false(plaster.processor.is_operator_needed(), "Abbinden braucht niemanden")
	EventBus.time_advanced.emit(step.machine_minutes)
	assert_true(plaster.processor.has_finished_job())


func test_analog_splint_skips_die_model() -> void:
	GameState.add_money(PRINTER.price)
	GameState.buy_upgrade(PRINTER)
	add_waiting_order("", false, SPLINT, true)
	take_scan()
	process_held_at(station("DisinfectionStation"))
	var money_before: int = GameState.money
	process_held_at(station("PlasterStation"))
	assert_eq(money_before - GameState.money, 2 * HARD_STONE.cost_per_unit, "Situationsmodelle aus Hartgips")
	process_held_at(station("TrimmerStation"))
	station("ModelStation").interact(player)
	assert_true(player.is_holding(), "Für eine Schiene wird kein Sägemodell gebraucht")
	process_held_at(station("LabScannerStation"))
	assert_eq(player.held.state, Workpiece.State.SCAN)


func work_at_without_taking(target: Station, minutes: float) -> void:
	target._on_operator_zone_body_entered(player)
	EventBus.time_advanced.emit(minutes)
	target._on_operator_zone_body_exited(player)


func test_disinfection_runs_without_operator() -> void:
	add_waiting_order("A2", false, null, true)
	take_scan()
	var bath: Station = station("DisinfectionStation")
	var step: StationData = bath.processor.get_step_for(player.held)
	bath.interact(player)
	work_at_without_taking(bath, step.manual_minutes)
	assert_false(bath.processor.is_operator_needed(), "Einwirkzeit läuft ohne Bediener")
	EventBus.time_advanced.emit(step.machine_minutes)
	assert_true(bath.processor.has_finished_job())


func test_old_save_job_adapts_to_new_route() -> void:
	var workpiece: Workpiece = Workpiece.new(1, preload("res://data/order_types/zirconia_crown.tres"))
	workpiece.is_analog = true
	workpiece.state = Workpiece.State.IMPRESSION
	var plaster: Station = station("PlasterStation")
	plaster.load_save_data({"jobs": [{"workpiece": SaveCodec.workpiece_to_dict(workpiece), "finished": false}]}, CONTENT)
	assert_eq(plaster.processor.jobs[0].workpiece.state, Workpiece.State.PINNED,
		"Ein Abdruck aus einem alten Spielstand liegt schon am Gipsplatz")

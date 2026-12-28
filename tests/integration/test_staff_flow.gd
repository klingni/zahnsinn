extends GameSceneTest
## Mitarbeiter, Automatisierung und Nebenraum in der echten Spielszene.

## Spielminuten pro Simulationsschritt.
const STEP_MINUTES: float = 5.0
const MAX_STEPS: int = 200

const PATH_END_TOLERANCE: float = 0.3
## Höchstens so lange auf die neue Wegekarte warten.
const NAVIGATION_WAIT_SECONDS: float = 5.0


func coordinator() -> StaffCoordinator:
	return game.get_node("Staff") as StaffCoordinator


func hire(type_id: StringName) -> Worker:
	var member: StaffMember = GameState.hire(CONTENT.find_employee_type(type_id))
	var worker: Worker = coordinator().get_worker(member.id)
	worker.instant_travel = true
	return worker


## Lässt die Simulation laufen, bis `condition` erfüllt ist. Gibt false bei Zeitüberschreitung zurück.
func run_until(condition: Callable) -> bool:
	for i: int in MAX_STEPS:
		if condition.call():
			return true
		await wait_physics_frames(2)
		EventBus.time_advanced.emit(STEP_MINUTES)
	return bool(condition.call())


func test_journeyman_makes_a_whole_crown_alone() -> void:
	var worker: Worker = hire(&"journeyman")
	var order: Order = add_waiting_order("A2")
	var shipped: bool = await run_until(func() -> bool: return order.status == Order.Status.SHIPPED)
	assert_true(shipped, "Geselle sollte die Krone allein fertigstellen")
	await wait_physics_frames(2)
	assert_false(order.complaint_pending)
	assert_eq(GameState.day_stats.orders_completed, 1)
	assert_null(worker.held)
	assert_eq(worker.get_phase(), Worker.Phase.IDLE)


func test_journeyman_quality_and_master_quality() -> void:
	var journeyman: EmployeeTypeData = CONTENT.find_employee_type(&"journeyman")
	var expected: int = Workpiece.QUALITY_MAX - 3 * journeyman.quality_penalty_per_craft_step
	var shipped_quality: Array[int] = []
	EventBus.workpiece_shipped.connect(func(w: Workpiece) -> void: shipped_quality.append(w.quality))
	hire(&"journeyman")
	var order: Order = add_waiting_order("A2")
	await run_until(func() -> bool: return order.status == Order.Status.SHIPPED)
	assert_eq(shipped_quality, [expected], "Drei Handwerksschritte (CAD, Ausarbeiten, Malen)")


func test_apprentice_accepts_order_but_leaves_cad_to_others() -> void:
	var worker: Worker = hire(&"apprentice")
	add_waiting_order("A2")
	var intake: Station = station("IntakeStation")
	var done: bool = await run_until(func() -> bool: return intake.processor.has_finished_job())
	assert_true(done, "Azubi nimmt den Auftrag an")
	for i: int in 5:
		await wait_physics_frames(2)
		EventBus.time_advanced.emit(STEP_MINUTES)
	assert_null(worker.held, "Azubi trägt den Scan nicht zum CAD")
	assert_true(station("CadStation").processor.jobs.is_empty())


func test_apprentice_loads_and_unloads_sinter_furnace() -> void:
	var worker: Worker = hire(&"apprentice")
	add_waiting_order("A2")
	var workpiece: Workpiece = OrderManager.accept_next_order()
	workpiece.state = Workpiece.State.MILLED
	worker.hold(workpiece)
	var furnace: Station = station("SinterFurnace")
	var sintered: bool = await run_until(func() -> bool: return workpiece.state == Workpiece.State.SINTERED)
	assert_true(sintered, "Ausarbeiten und Sintern macht der Azubi")
	# Malen darf der Azubi nicht: Die Krone bleibt im Ofen liegen.
	assert_true(furnace.processor.has_finished_job())


func test_firing_drops_carried_workpiece() -> void:
	var worker: Worker = hire(&"journeyman")
	add_waiting_order()
	worker.hold(OrderManager.accept_next_order())
	GameState.fire(GameState.staff[0])
	await wait_physics_frames(1)
	assert_eq(coordinator().get_workers().size(), 0)
	assert_eq(get_tree().get_nodes_in_group(DroppedWorkpiece.GROUP).size(), 1)


func test_staff_and_carried_workpiece_survive_save_and_load() -> void:
	var worker: Worker = hire(&"master")
	add_waiting_order()
	var workpiece: Workpiece = OrderManager.accept_next_order()
	workpiece.state = Workpiece.State.SINTERED
	worker.hold(workpiece)
	TimeManager.stop_day()
	game._on_next_day_requested()
	TimeManager.stop_day()
	var name_before: String = worker.member.display_name
	await stop_game()
	SaveManager.start_new_game()
	assert_true(SaveManager.load_game())
	await start_game()
	TimeManager.stop_day()
	var workers: Array[Worker] = coordinator().get_workers()
	assert_eq(workers.size(), 1)
	assert_eq(workers[0].member.display_name, name_before)
	assert_not_null(workers[0].held)
	assert_eq(workers[0].held.order_id, workpiece.order_id)
	assert_eq(workers[0].held.state, Workpiece.State.SINTERED)


func test_magazine_mills_without_menu() -> void:
	GameState.money = 100000
	GameState.buy_upgrade(CONTENT.find_upgrade(&"mill_magazine"))
	var milling: Station = station("MillingStation")
	var menu: MaterialMenu = game.get_node("UI/MaterialMenu") as MaterialMenu
	for i: int in 2:
		add_waiting_order("A2")
		var workpiece: Workpiece = OrderManager.accept_next_order()
		workpiece.state = Workpiece.State.DESIGN
		player.hold(workpiece)
		milling.interact(player)
		assert_false(menu.visible, "Kein Rohling-Menü mit Magazin")
		assert_eq(workpiece.material, material_for("A2"))
	assert_eq(milling.processor.jobs.size(), 2)
	EventBus.time_advanced.emit(milling.processor.data.machine_minutes)
	assert_true(milling.processor.jobs[0].finished)
	assert_false(milling.processor.jobs[1].finished, "Nacheinander, nicht gleichzeitig")


func test_auto_intake_accepts_orders_alone() -> void:
	GameState.money = 100000
	GameState.buy_upgrade(CONTENT.find_upgrade(&"auto_intake"))
	add_waiting_order()
	add_waiting_order()
	EventBus.time_advanced.emit(1.0)
	var intake: Station = station("IntakeStation")
	assert_eq(intake.processor.jobs.size(), 2)
	assert_true(intake.processor.jobs[0].finished)
	assert_false(OrderManager.has_waiting_order())


func test_annex_opens_wall_and_places_appear_after_purchase() -> void:
	var blocker: UpgradeGate = game.get_node("Lab/AnnexBlocker") as UpgradeGate
	var annex: UpgradeGate = game.get_node("Lab/Annex") as UpgradeGate
	var cad2: Station = station("CadStation2")
	assert_true(blocker.visible)
	assert_false(annex.visible)
	GameState.money = 100000
	assert_false(GameState.buy_upgrade(CONTENT.find_upgrade(&"annex_cad")), "Erst der Nebenraum")
	assert_true(GameState.buy_upgrade(CONTENT.find_upgrade(&"annex")))
	assert_false(blocker.visible)
	assert_eq((blocker.get_node("Wall") as StaticBody3D).collision_layer, 0)
	assert_true(annex.visible)
	assert_false(cad2.visible)
	assert_true(GameState.buy_upgrade(CONTENT.find_upgrade(&"annex_cad")))
	assert_true(cad2.visible)


func test_navigation_reaches_stations_and_annex() -> void:
	GameState.money = 100000
	GameState.buy_upgrade(CONTENT.find_upgrade(&"annex"))
	GameState.buy_upgrade(CONTENT.find_upgrade(&"annex_glazing"))
	var map: RID = game.get_node("Lab").get_world_3d().navigation_map
	var start: Vector3 = (game.get_node("Lab/StaffSpawn") as Node3D).global_position
	# Godot übernimmt die neue Karte im Hintergrund; wie lange das dauert, hängt vom Rechner ab.
	var annex_target: Vector3 = station("GlazingStation2").get_operator_position()
	await wait_until(func() -> bool:
		var annex_path: PackedVector3Array = NavigationServer3D.map_get_path(map, start, annex_target, true)
		return not annex_path.is_empty() and annex_path[annex_path.size() - 1].distance_to(annex_target) < PATH_END_TOLERANCE
	, NAVIGATION_WAIT_SECONDS)
	for station_name: String in ["GlazingStation", "MillingStation", "GlazingStation2"]:
		var target: Vector3 = station(station_name).get_operator_position()
		var path: PackedVector3Array = NavigationServer3D.map_get_path(map, start, target, true)
		assert_false(path.is_empty(), "Weg zu %s" % station_name)
		if not path.is_empty():
			assert_lt(path[path.size() - 1].distance_to(target), PATH_END_TOLERANCE, "Weg endet an %s" % station_name)

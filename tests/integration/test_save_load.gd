extends GameSceneTest
## Speichern und Laden über die echte Spielszene.


func test_save_and_load_restores_world_and_state() -> void:
	# Zwei Aufträge: einer im Sinterofen, einer in der Hand, einer am Boden
	for i: int in 3:
		add_waiting_order("A2")
	var furnace: Station = station("SinterFurnace")
	var in_furnace: Workpiece = OrderManager.accept_next_order()
	in_furnace.state = Workpiece.State.FINISHED_GREEN
	in_furnace.material = material_for("A2")
	furnace.insert_workpiece(in_furnace)
	EventBus.time_advanced.emit(40.0)
	var dropped: Workpiece = OrderManager.accept_next_order()
	player.hold(dropped)
	player.spawn_dropped_workpiece(player.take_held(), Vector3(1.0, 0.0, 1.0), 0.5)
	var held: Workpiece = OrderManager.accept_next_order()
	held.state = Workpiece.State.SCAN
	player.hold(held)
	GameState.money = 4321
	GameState.buy_upgrade(CONTENT.find_upgrade(&"blank_storage"))

	game._on_next_day_requested()
	assert_true(SaveManager.has_save())
	var saved_day: int = GameState.day
	assert_eq(SaveManager.get_saved_day(), saved_day)

	# Spielstand zurücksetzen, laden, Szene neu starten
	await stop_game()
	SaveManager.start_new_game()
	assert_true(SaveManager.load_game())
	assert_eq(GameState.day, saved_day)
	assert_eq(GameState.money, 4321 - CONTENT.find_upgrade(&"blank_storage").price)
	assert_true(GameState.has_upgrade(&"blank_storage"))
	assert_eq(OrderManager.get_open_orders().size(), 3)
	await start_game()

	var restored_furnace: Station = station("SinterFurnace")
	assert_eq(restored_furnace.processor.jobs.size(), 1)
	var job: StationJob = restored_furnace.processor.jobs[0]
	assert_eq(job.workpiece.order_id, in_furnace.order_id)
	assert_eq(job.workpiece.material, material_for("A2"))
	assert_almost_eq(job.machine_minutes_done, 40.0, 0.01)
	assert_true(player.is_holding())
	assert_eq(player.held.order_id, held.order_id)
	assert_eq(player.held.state, Workpiece.State.SCAN)
	var dropped_items: Array[Node] = get_tree().get_nodes_in_group(DroppedWorkpiece.GROUP)
	assert_eq(dropped_items.size(), 1)
	assert_eq((dropped_items[0] as DroppedWorkpiece).workpiece.order_id, dropped.order_id)


func test_corrupt_save_is_ignored() -> void:
	var file: FileAccess = FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
	file.store_string("{kaputt")
	file.close()
	assert_false(SaveManager.has_save())
	assert_false(SaveManager.load_game())

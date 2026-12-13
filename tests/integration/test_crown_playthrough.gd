extends GameSceneTest
## Spielt mit der echten Spielszene eine Zirkonkrone vom Auftrag bis zum Versand durch.


func test_full_crown_from_order_to_shipping() -> void:
	var order: Order = add_waiting_order("A2")
	var money_before: int = GameState.money

	take_scan()
	assert_eq(player.held.order_id, order.id)
	assert_eq(player.held.state, Workpiece.State.SCAN)

	var cad: Station = station("CadStation")
	cad.interact(player)
	work_at(cad, cad.processor.data.get_total_minutes())
	assert_eq(player.held.state, Workpiece.State.DESIGN)

	# Fräsen: Rohling in der passenden Farbe wählen
	var milling: Station = station("MillingStation")
	var menu: MaterialMenu = game.get_node("UI/MaterialMenu") as MaterialMenu
	milling.interact(player)
	assert_true(menu.visible, "Rohling-Menü sollte offen sein")
	var matching: MaterialData = material_for(order.shade)
	menu._choose(matching)
	finish_minigame()
	assert_false(player.is_holding(), "Werkstück liegt jetzt in der Fräsmaschine")
	work_at(milling, milling.processor.data.get_total_minutes())
	assert_eq(player.held.state, Workpiece.State.MILLED)
	assert_eq(player.held.quality, Workpiece.QUALITY_MAX)

	var finishing: Station = station("FinishingStation")
	finishing.interact(player)
	work_at(finishing, finishing.processor.data.get_total_minutes())
	assert_eq(player.held.state, Workpiece.State.FINISHED_GREEN)

	# Sinterofen läuft ohne Bediener
	var furnace: Station = station("SinterFurnace")
	furnace.interact(player)
	EventBus.time_advanced.emit(furnace.processor.data.get_total_minutes())
	furnace.interact(player)
	assert_eq(player.held.state, Workpiece.State.SINTERED)

	var glazing: Station = station("GlazingStation")
	glazing.interact(player)
	work_at(glazing, glazing.processor.data.get_total_minutes())
	assert_eq(player.held.state, Workpiece.State.GLAZED)

	var shipping: Station = station("ShippingStation")
	shipping.interact(player)
	shipping._on_operator_zone_body_entered(player)
	EventBus.time_advanced.emit(shipping.processor.data.get_total_minutes())
	assert_eq(order.status, Order.Status.SHIPPED)
	assert_false(order.complaint_pending)
	assert_eq(GameState.day_stats.orders_completed, 1)
	assert_eq(GameState.money - money_before, order.order_type.base_price - matching.cost_per_unit)


func test_rush_order_is_accepted_first_and_pays_surcharge() -> void:
	add_waiting_order("A2", false)
	var rush: Order = add_waiting_order("A3", true)
	take_scan()
	assert_eq(player.held.order_id, rush.id, "Eilaufträge zuerst")
	assert_gt(
		OrderRules.calculate_payment(rush.order_type, rush.practice, true, false),
		rush.order_type.base_price
	)


func test_wrong_station_rejects_workpiece() -> void:
	add_waiting_order()
	take_scan()
	station("SinterFurnace").interact(player)
	assert_true(player.is_holding(), "Ein Scan gehört nicht in den Sinterofen")


func test_drop_and_pick_up() -> void:
	add_waiting_order()
	take_scan()
	var workpiece: Workpiece = player.held
	player.drop_held()
	assert_false(player.is_holding())
	await wait_physics_frames(1)
	var dropped: Array[Node] = get_tree().get_nodes_in_group(DroppedWorkpiece.GROUP)
	assert_eq(dropped.size(), 1)
	(dropped[0] as DroppedWorkpiece)._interact(player)
	assert_eq(player.held, workpiece)

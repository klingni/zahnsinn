extends GameSceneTest
## Reklamationen, verpasste Termine, laufende Kosten und Ausbau.


func test_poor_quality_leads_to_complaint_and_free_remake_next_morning() -> void:
	var order: Order = add_waiting_order("A2")
	var workpiece: Workpiece = OrderManager.accept_next_order()
	workpiece.state = Workpiece.State.SHIPPED
	workpiece.quality = OrderRules.QUALITY_ACCEPTABLE - 10
	EventBus.workpiece_shipped.emit(workpiece)
	assert_true(order.complaint_pending)
	var reputation_before: int = GameState.reputation

	GameState.advance_day()
	TimeManager.start_day(GameState.day)

	assert_eq(GameState.day_stats.complaints, 1)
	assert_eq(GameState.reputation, reputation_before + OrderRules.REPUTATION_COMPLAINT)
	var remake: Order = null
	for open_order: Order in OrderManager.get_open_orders():
		if open_order.is_remake:
			remake = open_order
	assert_not_null(remake, "Neuanfertigung sollte angelegt sein")
	assert_eq(remake.status, Order.Status.WAITING)
	assert_eq(remake.shade, order.shade)
	assert_eq(OrderRules.calculate_payment(remake.order_type, remake.practice, remake.is_rush, true), 0)


func test_missed_deadline_costs_reputation_once() -> void:
	var order: Order = add_waiting_order()
	order.deadline = TimeManager.get_absolute_minute()
	var reputation_before: int = GameState.reputation
	EventBus.time_advanced.emit(1.0)
	TimeManager.clock.current_minute += 2.0
	EventBus.time_advanced.emit(1.0)
	EventBus.time_advanced.emit(1.0)
	assert_true(order.deadline_missed)
	assert_eq(GameState.reputation, reputation_before + OrderRules.REPUTATION_DEADLINE_MISSED)


func test_running_costs_are_charged_at_day_end() -> void:
	add_waiting_order()
	var furnace: Station = station("SinterFurnace")
	var workpiece: Workpiece = OrderManager.accept_next_order()
	workpiece.state = Workpiece.State.FINISHED_GREEN
	furnace.insert_workpiece(workpiece)
	EventBus.time_advanced.emit(60.0)
	var expected_power: float = furnace.processor.data.power_cost_per_hour
	assert_almost_eq(GameState.day_stats.electricity_costs, expected_power, 0.01)
	var money_before: int = GameState.money
	EventBus.day_ended.emit(GameState.day)
	assert_eq(GameState.day_stats.rent, CONTENT.rent_per_day)
	assert_eq(GameState.money, money_before - CONTENT.rent_per_day - roundi(expected_power))


func test_second_mill_appears_after_purchase() -> void:
	var second_mill: Station = station("MillingStation2")
	assert_false(second_mill.visible)
	assert_eq(second_mill.collision_layer, 0)
	GameState.money = 100000
	assert_true(GameState.buy_upgrade(CONTENT.find_upgrade(&"second_mill")))
	assert_true(second_mill.visible)
	assert_ne(second_mill.collision_layer, 0)


func test_sinter_capacity_upgrade_adds_slots() -> void:
	var furnace: Station = station("SinterFurnace")
	var before: int = furnace.processor.data.capacity
	GameState.money = 100000
	GameState.buy_upgrade(CONTENT.find_upgrade(&"sinter_capacity"))
	assert_eq(furnace.processor.data.capacity, before + 4)
	assert_eq(furnace.data.capacity, before, "Grundwerte bleiben unverändert")


func test_blank_storage_offers_more_blanks_at_mill() -> void:
	var basic: int = GameState.get_available_materials().size()
	GameState.money = 100000
	GameState.buy_upgrade(CONTENT.find_upgrade(&"blank_storage"))
	assert_eq(GameState.get_available_materials().size(), basic + 2)

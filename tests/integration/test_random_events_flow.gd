extends GameSceneTest
## Zufallsereignisse in der echten Spielszene.

const POWER: RandomEventData = preload("res://data/events/power_outage.tres")
const TOOL_BREAK: RandomEventData = preload("res://data/events/tool_break.tres")
const DELAY: RandomEventData = preload("res://data/events/material_delay.tres")
const VISIT: RandomEventData = preload("res://data/events/dentist_visit.tres")

var director: RandomEventDirector


func before_each() -> void:
	await super.before_each()
	director = game.get_node("Events") as RandomEventDirector
	director.finish_active()
	director.plan = null


func test_power_outage_pauses_machines_until_power_returns() -> void:
	add_waiting_order()
	take_scan()
	var cad: Station = station("CadStation")
	cad.interact(player)
	director.trigger(POWER)
	assert_false(GameState.power_on)
	cad._on_operator_zone_body_entered(player)
	EventBus.time_advanced.emit(cad.processor.jobs[0].step.manual_minutes)
	assert_false(cad.processor.has_finished_job(), "Ohne Strom kein CAD")
	director.finish_active()
	assert_true(GameState.power_on)
	EventBus.time_advanced.emit(cad.processor.jobs[0].step.manual_minutes)
	assert_true(cad.processor.has_finished_job())


func test_plaster_sets_during_power_outage() -> void:
	add_waiting_order("A2", false, null, true)
	take_scan()
	process_held_at(station("DisinfectionStation"))
	process_held_at(station("ModelStation"))
	var plaster: Station = station("PlasterStation")
	plaster.interact(player)
	finish_minigame()
	director.trigger(POWER)
	plaster._on_operator_zone_body_entered(player)
	EventBus.time_advanced.emit(plaster.processor.jobs[0].step.get_total_minutes())
	assert_true(plaster.processor.has_finished_job(), "Gips bindet auch ohne Strom ab")


func test_power_returns_at_day_end() -> void:
	director.trigger(POWER)
	EventBus.day_ended.emit(GameState.day)
	assert_true(GameState.power_on)


func test_tool_break_restarts_milling_and_costs_money() -> void:
	add_waiting_order("A2")
	take_scan()
	process_held_at(station("CadStation"))
	var mill: MillingStation = station("MillingStation") as MillingStation
	mill.interact(player)
	(game.get_node("UI/MaterialMenu") as MaterialMenu)._choose(material_for("A2"))
	finish_minigame()
	var job: StationJob = mill.processor.jobs[0]
	EventBus.time_advanced.emit(10.0)
	var money_before: int = GameState.money
	director.trigger(TOOL_BREAK)
	assert_eq(job.machine_minutes_done, 0.0, "Fräsen beginnt von vorn")
	assert_eq(
		money_before - GameState.money,
		mill.processor.data.tool_cost + material_for("A2").cost_per_unit,
		"Neuer Fräser und neuer Rohling"
	)
	assert_eq(GameState.day_stats.tool_costs, mill.processor.data.tool_cost)


func test_tool_break_waits_for_running_mill() -> void:
	director.trigger(TOOL_BREAK)
	assert_false(director.plan.started, "Ohne laufende Fräse wird es später erneut versucht")


func test_material_delay_blocks_shade_until_noon() -> void:
	add_waiting_order("A2")
	director.trigger(DELAY)
	assert_true(GameState.delayed_shades.has("A2"), "Gebrauchte Farbe fehlt")
	for material: MaterialData in GameState.get_available_materials():
		assert_ne(material.shade, "A2")
	director.finish_active()
	assert_false(GameState.delayed_shades.has("A2"))


func test_dentist_visit_talk() -> void:
	director.trigger(VISIT)
	var visitor: Visitor = game.get_node("Lab/VisitorSpot").get_child(0) as Visitor
	assert_not_null(visitor, "Zahnarzt steht in der Tür")
	var orders_before: int = OrderManager.get_open_orders().size()
	var reputation_before: int = GameState.reputation
	visitor.talked_to.emit()
	var got_order: bool = OrderManager.get_open_orders().size() == orders_before + 1
	var got_reputation: bool = GameState.reputation == reputation_before + VISIT.reputation_reward
	assert_true(got_order != got_reputation, "Entweder Eilauftrag oder Fachgespräch")
	if got_order:
		var order: Order = OrderManager.get_open_orders().back()
		assert_true(order.is_rush)
		assert_eq(order.status, Order.Status.WAITING)
	assert_false(director.is_active())


func test_dentist_leaves_annoyed_when_ignored() -> void:
	director.trigger(VISIT)
	var reputation_before: int = GameState.reputation
	director.finish_active()
	await wait_physics_frames(1)
	assert_eq(game.get_node("Lab/VisitorSpot").get_child_count(), 0)
	assert_eq(GameState.reputation, reputation_before + VISIT.reputation_penalty)

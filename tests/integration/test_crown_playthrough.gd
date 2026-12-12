extends GutTest
## Spielt mit der echten Hauptszene eine Zirkonkrone vom Auftrag bis zum Versand durch.

const MAIN_SCENE: PackedScene = preload("res://scenes/game.tscn")
const CONTENT: ContentData = preload("res://data/content.tres")

var _main: Node
var _player: Player


func before_each() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await wait_physics_frames(2)
	_player = _main.get_node("Player") as Player
	# Startbildschirm bestätigen → Tag beginnt, Aufträge gehen ein
	(_main.get_node("UI/PauseMenu") as PauseMenu).resume_requested.emit()


func after_each() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_main.queue_free()
	await wait_physics_frames(1)


func _station(node_name: String) -> Station:
	return _main.get_node("Lab/Stations/" + node_name) as Station


## Spieler an die Station stellen, Spielzeit laufen lassen, Werkstück entnehmen.
func _work_at(station: Station, minutes: float) -> void:
	station._on_operator_zone_body_entered(_player)
	EventBus.time_advanced.emit(minutes)
	station._on_operator_zone_body_exited(_player)
	assert_true(station.processor.has_finished_job(), "%s sollte fertig sein" % station.name)
	station.interact(_player)


func test_full_crown_from_order_to_shipping() -> void:
	assert_true(OrderManager.has_waiting_order(), "Morgens sollte ein Auftrag da sein")
	var money_before: int = GameState.money

	var intake: Station = _station("IntakeStation")
	intake.interact(_player)
	_work_at(intake, intake.data.get_total_minutes())
	assert_not_null(_player.held)
	assert_eq(_player.held.state, Workpiece.State.SCAN)
	var order: Order = OrderManager.get_order(_player.held.order_id)

	var cad: Station = _station("CadStation")
	cad.interact(_player)
	_work_at(cad, cad.data.get_total_minutes())
	assert_eq(_player.held.state, Workpiece.State.DESIGN)

	# Fräsen: Rohling in der passenden Farbe wählen
	var milling: Station = _station("MillingStation")
	var menu: MaterialMenu = _main.get_node("UI/MaterialMenu") as MaterialMenu
	milling.interact(_player)
	assert_true(menu.visible, "Rohling-Menü sollte offen sein")
	var matching: MaterialData = null
	for material: MaterialData in CONTENT.materials:
		if material.shade == order.shade:
			matching = material
	menu._choose(matching)
	assert_false(_player.is_holding(), "Werkstück liegt jetzt in der Fräsmaschine")
	_work_at(milling, milling.data.get_total_minutes())
	assert_eq(_player.held.state, Workpiece.State.MILLED)
	assert_eq(_player.held.quality, Workpiece.QUALITY_MAX)

	var finishing: Station = _station("FinishingStation")
	finishing.interact(_player)
	_work_at(finishing, finishing.data.get_total_minutes())
	assert_eq(_player.held.state, Workpiece.State.FINISHED_GREEN)

	# Sinterofen läuft ohne Bediener
	var furnace: Station = _station("SinterFurnace")
	furnace.interact(_player)
	EventBus.time_advanced.emit(furnace.data.get_total_minutes())
	furnace.interact(_player)
	assert_eq(_player.held.state, Workpiece.State.SINTERED)

	var glazing: Station = _station("GlazingStation")
	glazing.interact(_player)
	_work_at(glazing, glazing.data.get_total_minutes())
	assert_eq(_player.held.state, Workpiece.State.GLAZED)

	var shipping: Station = _station("ShippingStation")
	shipping.interact(_player)
	shipping._on_operator_zone_body_entered(_player)
	EventBus.time_advanced.emit(shipping.data.get_total_minutes())
	assert_eq(order.status, Order.Status.SHIPPED)
	assert_eq(GameState.day_stats.orders_completed, 1)
	assert_eq(GameState.money - money_before, order.order_type.base_price - matching.cost_per_unit)


func test_wrong_station_rejects_workpiece() -> void:
	var intake: Station = _station("IntakeStation")
	intake.interact(_player)
	_work_at(intake, intake.data.get_total_minutes())
	var furnace: Station = _station("SinterFurnace")
	furnace.interact(_player)
	assert_true(_player.is_holding(), "Ein Scan gehört nicht in den Sinterofen")


func test_drop_and_pick_up() -> void:
	var intake: Station = _station("IntakeStation")
	intake.interact(_player)
	_work_at(intake, intake.data.get_total_minutes())
	var workpiece: Workpiece = _player.held
	_player.drop_held()
	assert_false(_player.is_holding())
	await wait_physics_frames(1)
	var dropped: DroppedWorkpiece = null
	for child: Node in _main.get_children():
		if child is DroppedWorkpiece:
			dropped = child as DroppedWorkpiece
	assert_not_null(dropped)
	dropped._interact(_player)
	assert_eq(_player.held, workpiece)

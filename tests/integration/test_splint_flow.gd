extends GameSceneTest
## Aufbissschiene: 3D-Drucker kaufen, Schiene vom Scan bis zum Versand.

const SPLINT: OrderTypeData = preload("res://data/order_types/splint.tres")
const PRINTER: UpgradeData = preload("res://data/upgrades/printer.tres")
const RESIN: MaterialData = preload("res://data/materials/resin_splint.tres")


func _buy_printer() -> void:
	GameState.add_money(PRINTER.price)
	assert_true(GameState.buy_upgrade(PRINTER))


func test_printer_corner_appears_after_purchase() -> void:
	assert_false(station("PrinterStation").is_available())
	assert_false(station("CuringStation").is_available())
	_buy_printer()
	assert_true(station("PrinterStation").is_available())
	assert_true(station("CuringStation").is_available())


func test_full_splint_from_order_to_shipping() -> void:
	_buy_printer()
	var order: Order = add_waiting_order("", false, SPLINT)
	var money_before: int = GameState.money
	take_scan()
	assert_eq(player.held.order_type, SPLINT)

	var cad: Station = station("CadStation")
	assert_eq(cad.get_prompt(player), tr("PROMPT_ACTION") % tr("STATION_CAD_SPLINT_ACTION"))
	process_held_at(cad)
	assert_eq(player.held.state, Workpiece.State.DESIGN)

	station("MillingStation").interact(player)
	assert_true(player.is_holding(), "Eine Schiene wird nicht gefräst")

	process_held_at(station("PrinterStation"))
	assert_eq(player.held.state, Workpiece.State.PRINTED)
	process_held_at(station("CuringStation"))
	assert_eq(player.held.state, Workpiece.State.CURED)
	process_held_at(station("FinishingStation"))
	assert_eq(player.held.state, Workpiece.State.POLISHED)

	var shipping: Station = station("ShippingStation")
	shipping.interact(player)
	shipping._on_operator_zone_body_entered(player)
	EventBus.time_advanced.emit(SPLINT.steps.back().get_total_minutes())
	assert_eq(order.status, Order.Status.SHIPPED)
	assert_eq(GameState.money - money_before, SPLINT.base_price - RESIN.cost_per_unit)


func test_crown_does_not_fit_printer() -> void:
	_buy_printer()
	add_waiting_order("A2")
	take_scan()
	process_held_at(station("CadStation"))
	station("PrinterStation").interact(player)
	assert_true(player.is_holding(), "Kronen werden hier nicht gedruckt")

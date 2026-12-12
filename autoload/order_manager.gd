extends Node
## Erzeugt Aufträge und verwaltet deren Status und Deadlines.

const CONTENT: ContentData = preload("res://data/content.tres")

## Wie viele Aufträge morgens eingehen (Etappe 1: 1–2).
const ORDERS_PER_DAY_MIN: int = 1
const ORDERS_PER_DAY_MAX: int = 2
## Mögliche Liefertermine (Minuten seit Mitternacht) für Aufträge des Tages.
const DEADLINE_CHOICES: Array[int] = [13 * 60, 14 * 60, 15 * 60, 15 * 60 + 30]
## Zähne nach FDI-Schema, für die vollanatomische Zirkonkronen typisch sind
## (Prämolaren und Molaren).
const TEETH: Array[int] = [14, 15, 16, 17, 24, 25, 26, 27, 34, 35, 36, 37, 44, 45, 46, 47]

var _orders: Array[Order] = []
var _next_id: int = 1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	EventBus.day_started.connect(_on_day_started)
	EventBus.workpiece_state_changed.connect(_on_workpiece_state_changed)
	EventBus.workpiece_shipped.connect(_on_workpiece_shipped)


func get_order(order_id: int) -> Order:
	for order: Order in _orders:
		if order.id == order_id:
			return order
	return null


func get_open_orders() -> Array[Order]:
	var result: Array[Order] = []
	for order: Order in _orders:
		if order.is_open():
			result.append(order)
	return result


func has_waiting_order() -> bool:
	return _orders.any(func(o: Order) -> bool: return o.status == Order.Status.WAITING)


## Nimmt den ältesten wartenden Auftrag an und gibt das zugehörige Werkstück zurück.
func accept_next_order() -> Workpiece:
	for order: Order in _orders:
		if order.status == Order.Status.WAITING:
			order.status = Order.Status.IN_PROGRESS
			EventBus.orders_changed.emit()
			return Workpiece.new(order.id, order.order_type)
	return null


func create_order(day: int) -> Order:
	var order: Order = Order.new()
	order.id = _next_id
	_next_id += 1
	order.order_type = CONTENT.order_types[0]
	order.practice = CONTENT.practices[_rng.randi_range(0, CONTENT.practices.size() - 1)]
	order.tooth = TEETH[_rng.randi_range(0, TEETH.size() - 1)]
	var shades: PackedStringArray = CONTENT.get_available_shades()
	order.shade = shades[_rng.randi_range(0, shades.size() - 1)]
	var deadline_minute: int = DEADLINE_CHOICES[_rng.randi_range(0, DEADLINE_CHOICES.size() - 1)]
	order.deadline = GameClock.to_absolute_minute(day, deadline_minute)
	_orders.append(order)
	return order


func _on_day_started(day: int) -> void:
	var count: int = _rng.randi_range(ORDERS_PER_DAY_MIN, ORDERS_PER_DAY_MAX)
	for i: int in count:
		var order: Order = create_order(day)
		EventBus.order_received.emit(order.id)
		_announce(order)
	EventBus.orders_changed.emit()


func _announce(order: Order) -> void:
	var quote: String = ""
	if not order.practice.quotes.is_empty():
		quote = tr(order.practice.quotes[_rng.randi_range(0, order.practice.quotes.size() - 1)])
	EventBus.notification_posted.emit(
		tr("MSG_ORDER_RECEIVED") % [tr(order.practice.display_name), quote]
	)


func _on_workpiece_state_changed(workpiece: Workpiece) -> void:
	var order: Order = get_order(workpiece.order_id)
	if order != null:
		order.workpiece_state = workpiece.state
		EventBus.orders_changed.emit()


func _on_workpiece_shipped(workpiece: Workpiece) -> void:
	var order: Order = get_order(workpiece.order_id)
	if order == null or order.status == Order.Status.SHIPPED:
		return
	order.status = Order.Status.SHIPPED
	order.workpiece_state = workpiece.state
	var is_late: bool = order.is_late_at(TimeManager.get_absolute_minute())
	var payment: int = OrderRules.calculate_payment(order.order_type, workpiece.quality, is_late)
	var reputation_delta: int = OrderRules.calculate_reputation_delta(workpiece.quality, is_late)
	EventBus.order_completed.emit(order.id, payment, reputation_delta, is_late)
	EventBus.orders_changed.emit()
	EventBus.notification_posted.emit(
		tr("MSG_ORDER_SHIPPED") % [order.id, payment, workpiece.quality]
	)

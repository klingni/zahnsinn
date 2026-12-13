extends Node
## Plant Aufträge, lässt sie zur richtigen Zeit eingehen und verwaltet
## Status, Liefertermine und Reklamationen.

const CONTENT: ContentData = preload("res://data/content.tres")
## Uhrzeit, zu der Reklamationen vom Vortag per Anruf eingehen.
const COMPLAINT_CALL_MINUTE: int = 7 * 60

var _orders: Array[Order] = []
var _next_id: int = 1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _generator: OrderGenerator = OrderGenerator.new(CONTENT, _rng)


func _ready() -> void:
	_rng.randomize()
	EventBus.day_started.connect(_on_day_started)
	EventBus.time_advanced.connect(_on_time_advanced)
	EventBus.workpiece_state_changed.connect(_on_workpiece_state_changed)
	EventBus.workpiece_shipped.connect(_on_workpiece_shipped)


## Neues Spiel: alle Aufträge verwerfen.
func reset() -> void:
	_orders.clear()
	_next_id = 1
	EventBus.orders_changed.emit()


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


## Nimmt den ältesten wartenden Auftrag an (Eilaufträge zuerst) und gibt das
## zugehörige Werkstück zurück.
func accept_next_order() -> Workpiece:
	var next: Order = null
	for order: Order in _orders:
		if order.status != Order.Status.WAITING:
			continue
		if next == null or (order.is_rush and not next.is_rush):
			next = order
	if next == null:
		return null
	next.status = Order.Status.IN_PROGRESS
	EventBus.orders_changed.emit()
	var workpiece: Workpiece = Workpiece.new(next.id, next.order_type)
	workpiece.is_analog = next.is_analog
	return workpiece


# --- Speichern ---

func to_dict() -> Dictionary:
	var orders: Array[Dictionary] = []
	for order: Order in _orders:
		orders.append(SaveCodec.order_to_dict(order))
	return {"next_id": _next_id, "orders": orders}


func from_dict(data: Dictionary) -> void:
	_orders.clear()
	for entry: Variant in data.get("orders", []) as Array:
		if entry is Dictionary:
			var order: Order = SaveCodec.order_from_dict(entry as Dictionary, CONTENT)
			if order != null:
				_orders.append(order)
	_next_id = int(data.get("next_id", 1))
	for order: Order in _orders:
		_next_id = maxi(_next_id, order.id + 1)
	EventBus.orders_changed.emit()


## Eilauftrag, den ein Zahnarzt persönlich vorbeibringt: sofort da, fällig
## zum Feierabend. Die Meldung dazu kommt vom Ereignis-System.
func add_hand_delivered_rush_order(practice: PracticeData) -> Order:
	var day: int = TimeManager.get_day()
	var order_type: OrderTypeData = _generator.pick_order_type(GameState.owned_upgrade_ids)
	var order: Order = _generator.create_order(day, GameState.reputation, true, order_type)
	order.practice = practice
	order.is_analog = false
	order.arrival = TimeManager.get_absolute_minute()
	order.deadline = GameClock.to_absolute_minute(day, OrderGenerator.RUSH_DEADLINE_MINUTE)
	order.status = Order.Status.WAITING
	add_order(order)
	EventBus.order_received.emit(order.id)
	return order


# --- Ablauf ---

## Fügt einen Auftrag hinzu und vergibt die ID. Geplante Aufträge gehen zu
## ihrer `arrival`-Zeit ein, wartende sofort.
func add_order(order: Order) -> void:
	order.id = _next_id
	_next_id += 1
	_orders.append(order)
	EventBus.orders_changed.emit()


func _on_day_started(day: int) -> void:
	_process_complaints(day)
	_prune_shipped_orders()
	if GameState.is_tutorial_active() and GameState.tutorial_order_id == 0 and CONTENT.tutorial != null:
		# Geführter erster Tag: nur der eine ruhige Auftrag
		var tutorial_order: Order = _generator.create_tutorial_order(day, CONTENT.tutorial)
		add_order(tutorial_order)
		GameState.tutorial_order_id = tutorial_order.id
	else:
		for order: Order in _generator.generate_day(day, GameState.reputation, GameState.owned_upgrade_ids):
			add_order(order)
	_process_arrivals(GameClock.to_absolute_minute(day, TimeManager.get_minute_of_day()))
	EventBus.orders_changed.emit()


func _on_time_advanced(_minutes: float) -> void:
	var now: int = TimeManager.get_absolute_minute()
	_process_arrivals(now)
	_check_deadlines(now)


func _process_arrivals(now: int) -> void:
	var changed: bool = false
	for order: Order in _orders:
		if order.status == Order.Status.SCHEDULED and order.arrival <= now:
			order.status = Order.Status.WAITING
			EventBus.order_received.emit(order.id)
			_announce_arrival(order)
			changed = true
	if changed:
		EventBus.orders_changed.emit()


func _check_deadlines(now: int) -> void:
	for order: Order in _orders:
		if order.is_open() and not order.deadline_missed and order.is_late_at(now):
			order.deadline_missed = true
			EventBus.order_deadline_missed.emit(order.id, OrderRules.REPUTATION_DEADLINE_MISSED)
			EventBus.notification_posted.emit(
				tr("MSG_DEADLINE_MISSED") % [
					tr(order.practice.display_name), _pick_quote(order.practice.late_quotes), order.id
				]
			)
			EventBus.orders_changed.emit()


## Reklamationen vom Vortag: Anruf, Rufverlust und kostenlose Neuanfertigung.
func _process_complaints(day: int) -> void:
	var remakes: Array[Order] = []
	for order: Order in _orders:
		if order.status != Order.Status.SHIPPED or not order.complaint_pending:
			continue
		order.complaint_pending = false
		var remake: Order = _generator.create_remake(order, day, COMPLAINT_CALL_MINUTE)
		remakes.append(remake)
		EventBus.order_complaint.emit(order.id, OrderRules.REPUTATION_COMPLAINT)
		EventBus.notification_posted.emit(
			tr("MSG_COMPLAINT") % [
				tr(order.practice.display_name), _pick_quote(order.practice.complaint_quotes), order.id
			]
		)
	for remake: Order in remakes:
		add_order(remake)


func _prune_shipped_orders() -> void:
	var kept: Array[Order] = []
	for order: Order in _orders:
		if order.status != Order.Status.SHIPPED or order.complaint_pending:
			kept.append(order)
	_orders = kept


func _announce_arrival(order: Order) -> void:
	var practice_name: String = tr(order.practice.display_name)
	if order.is_remake:
		EventBus.notification_posted.emit(tr("MSG_REMAKE_RECEIVED") % [order.id, practice_name])
	elif order.is_rush:
		EventBus.notification_posted.emit(
			tr("MSG_RUSH_RECEIVED") % [
				practice_name,
				GameClock.format_minute(order.deadline % GameClock.MINUTES_PER_DAY),
				_pick_quote(order.practice.quotes),
			]
		)
	else:
		EventBus.notification_posted.emit(
			tr("MSG_ORDER_RECEIVED") % [
				practice_name, OrderText.describe_work(order), _pick_quote(_get_arrival_quotes(order))
			]
		)


func _get_arrival_quotes(order: Order) -> PackedStringArray:
	if order.is_analog and not order.practice.analog_quotes.is_empty():
		return order.practice.analog_quotes
	return order.practice.quotes


func _pick_quote(quotes: PackedStringArray) -> String:
	if quotes.is_empty():
		return ""
	return tr(quotes[_rng.randi_range(0, quotes.size() - 1)])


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
	order.complaint_pending = OrderRules.needs_remake(workpiece.quality)
	var is_late: bool = order.is_late_at(TimeManager.get_absolute_minute())
	var payment: int = OrderRules.calculate_payment(
		order.order_type, order.practice, order.is_rush, order.is_remake, order.is_analog
	)
	var reputation_delta: int = OrderRules.calculate_reputation_delta(workpiece.quality)
	EventBus.order_completed.emit(order.id, payment, reputation_delta, is_late)
	EventBus.orders_changed.emit()
	EventBus.notification_posted.emit(
		tr("MSG_ORDER_SHIPPED") % [order.id, payment, workpiece.quality]
	)

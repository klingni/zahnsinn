class_name OrderText
extends RefCounted
## Formatiert Aufträge für Auftragstafel und Auftragsliste.


## `line_key`: Übersetzungsschlüssel des Formats (einzeilig für die Liste,
## zweizeilig für die Tafel an der Wand).
static func format_line(
	order: Order, current_day: int, current_absolute_minute: int, line_key: String = "ORDER_LINE"
) -> String:
	var status: String
	if order.status == Order.Status.WAITING:
		status = TranslationServer.translate("STATUS_WAITING_FOR_INTAKE")
	else:
		status = TranslationServer.translate(Workpiece.get_state_key(order.workpiece_state))
	if order.is_late_at(current_absolute_minute):
		status += " – " + TranslationServer.translate("ORDER_LATE")
	var tags: String = ""
	if order.is_rush:
		tags += TranslationServer.translate("ORDER_TAG_RUSH")
	if order.is_remake:
		tags += TranslationServer.translate("ORDER_TAG_REMAKE")
	return TranslationServer.translate(line_key) % [
		order.id,
		tags + TranslationServer.translate(order.practice.display_name),
		order.tooth,
		order.shade,
		format_deadline(order.deadline, current_day),
		status,
	]


static func format_deadline(deadline: int, current_day: int) -> String:
	@warning_ignore("integer_division")
	var deadline_day: int = deadline / GameClock.MINUTES_PER_DAY + 1
	var time_text: String = GameClock.format_minute(deadline % GameClock.MINUTES_PER_DAY)
	if deadline_day == current_day:
		return TranslationServer.translate("ORDER_DEADLINE_TODAY") % time_text
	return TranslationServer.translate("ORDER_DEADLINE_OTHER_DAY") % [deadline_day, time_text]


## Alle offenen Aufträge als mehrzeiliger Text.
static func format_open_orders(line_key: String = "ORDER_LINE") -> String:
	var orders: Array[Order] = OrderManager.get_open_orders()
	if orders.is_empty():
		return TranslationServer.translate("ORDERS_EMPTY")
	var lines: PackedStringArray = PackedStringArray()
	for order: Order in orders:
		lines.append(
			format_line(order, TimeManager.get_day(), TimeManager.get_absolute_minute(), line_key)
		)
	return "\n".join(lines)

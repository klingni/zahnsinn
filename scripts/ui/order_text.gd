class_name OrderText
extends RefCounted
## Formatiert Aufträge für Auftragstafel und Auftragsliste.

## FDI-Kiefercodes 01 (Oberkiefer) und 02 (Unterkiefer).
const FDI_UPPER_JAW: int = 1
const FDI_LOWER_JAW: int = 2


## `line_key`: Übersetzungsschlüssel des Formats (einzeilig für die Liste,
## zweizeilig für die Tafel an der Wand).
static func format_line(
	order: Order, current_day: int, current_absolute_minute: int, line_key: String = "ORDER_LINE"
) -> String:
	return TranslationServer.translate(line_key) % [
		order.id,
		get_tags(order) + TranslationServer.translate(order.practice.display_name),
		describe_work(order),
		format_deadline(order.deadline, current_day),
		get_status(order, current_absolute_minute),
	]


## Bearbeitungsstand, z. B. „Gefräst“, bei Verspätung mit Hinweis.
static func get_status(order: Order, current_absolute_minute: int) -> String:
	var status: String = TranslationServer.translate("STATUS_WAITING_FOR_INTAKE")
	if order.status != Order.Status.WAITING:
		status = TranslationServer.translate(Workpiece.get_state_key(order.workpiece_state))
	if order.is_late_at(current_absolute_minute):
		status += " – " + TranslationServer.translate("ORDER_LATE")
	return status


## Vorangestellte Kennzeichen für Eilaufträge und Neuanfertigungen.
static func get_tags(order: Order) -> String:
	var tags: String = ""
	if order.is_rush:
		tags += TranslationServer.translate("ORDER_TAG_RUSH")
	if order.is_remake:
		tags += TranslationServer.translate("ORDER_TAG_REMAKE")
	return tags


## Was zu tun ist, z. B. „Zirkonkrone · Zahn 36 · A2 · Abdruck“.
static func describe_work(order: Order) -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append(TranslationServer.translate(order.order_type.short_name))
	parts.append(format_tooth(order.tooth))
	if order.needs_shade_taking():
		parts.append(TranslationServer.translate("ORDER_SHADE_IN_LAB"))
	elif not order.shade.is_empty():
		parts.append(TextFormat.shade(order.shade))
	if order.is_analog:
		parts.append(TranslationServer.translate("ORDER_TAG_ANALOG"))
	return " · ".join(parts)


## Zahn oder Kiefer nach FDI: 36 → „Zahn 36“, 1 → „Oberkiefer“.
static func format_tooth(tooth: int) -> String:
	match tooth:
		FDI_UPPER_JAW:
			return TranslationServer.translate("ORDER_JAW_UPPER")
		FDI_LOWER_JAW:
			return TranslationServer.translate("ORDER_JAW_LOWER")
	return TranslationServer.translate("ORDER_TOOTH") % tooth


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

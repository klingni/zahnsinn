class_name IntakeStation
extends Station
## Auftragseingang: Neue Aufträge annehmen. Nach kurzer Prüfung liegt der
## Scan samt Auftragszettel in einer Arbeitskiste bereit.
## Mit Auftrags-Autopilot werden Aufträge selbstständig angenommen.


func _ready() -> void:
	super._ready()
	EventBus.time_advanced.connect(_on_time_for_auto_accept)
	EventBus.orders_changed.connect(_try_auto_accept)
	EventBus.upgrades_changed.connect(_try_auto_accept)


func _get_site_kind() -> WorkSite.Kind:
	return WorkSite.Kind.INTAKE


## Nimmt den nächsten wartenden Auftrag an. Gibt false zurück, wenn es keinen
## gibt oder kein Platz frei ist.
func accept_order() -> bool:
	if not is_available() or not processor.has_free_slot() or not OrderManager.has_waiting_order():
		return false
	var workpiece: Workpiece = OrderManager.accept_next_order()
	return workpiece != null and insert_workpiece(workpiece)


func _interact_empty_handed(_player: Player) -> void:
	accept_order()


func _get_empty_hand_prompt() -> String:
	if processor.has_free_slot() and OrderManager.has_waiting_order():
		if processor.data.auto_accept_orders:
			return tr("STATUS_WORKING")
		return tr("PROMPT_ACTION") % tr(data.insert_action)
	if not processor.jobs.is_empty():
		return tr("STATUS_WORKING")
	return tr("STATUS_NO_ORDERS")


func _on_time_for_auto_accept(_minutes: float) -> void:
	_try_auto_accept()


func _try_auto_accept() -> void:
	if not processor.data.auto_accept_orders:
		return
	while accept_order():
		pass

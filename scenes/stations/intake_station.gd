class_name IntakeStation
extends Station
## Auftragseingang: Neue Aufträge annehmen. Nach kurzer Prüfung liegt der
## Scan samt Auftragszettel in einer Arbeitskiste bereit.


func _interact_empty_handed(_player: Player) -> void:
	if not processor.has_free_slot() or not OrderManager.has_waiting_order():
		return
	var workpiece: Workpiece = OrderManager.accept_next_order()
	if workpiece != null:
		insert_workpiece(workpiece)


func _get_empty_hand_prompt() -> String:
	if processor.has_free_slot() and OrderManager.has_waiting_order():
		return tr("PROMPT_ACTION") % tr(data.insert_action)
	if not processor.jobs.is_empty():
		return tr("STATUS_WORKING")
	return tr("STATUS_NO_ORDERS")

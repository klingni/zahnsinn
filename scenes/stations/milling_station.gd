class_name MillingStation
extends Station
## CAM + Fräsmaschine: Vor dem Fräsen wählt der Spieler einen Rohling.
## Passt dessen Farbe nicht zum Auftrag, sinkt die Qualität.

const CONTENT: ContentData = preload("res://data/content.tres")


func _begin_insert(player: Player) -> void:
	var workpiece: Workpiece = player.held
	var order: Order = OrderManager.get_order(workpiece.order_id)
	var shade: String = order.shade if order != null else ""
	EventBus.material_selection_requested.emit(
		CONTENT.materials, shade, _on_material_selected.bind(player, workpiece, shade)
	)


func _on_material_selected(material: MaterialData, player: Player, workpiece: Workpiece, shade: String) -> void:
	# Abbruch oder der Spieler hält inzwischen etwas anderes
	if material == null or player.held != workpiece or not processor.can_accept(workpiece):
		return
	player.take_held()
	workpiece.material = material
	var penalty: int = OrderRules.get_material_penalty(shade, material)
	workpiece.reduce_quality(penalty)
	EventBus.material_used.emit(material)
	if penalty > 0:
		EventBus.notification_posted.emit(tr("MSG_WRONG_SHADE") % [material.shade, shade])
	insert_workpiece(workpiece)

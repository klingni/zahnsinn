class_name MillingStation
extends Station
## CAM + Fräsmaschine: Vor dem Fräsen wählt der Spieler einen Rohling.
## Passt dessen Farbe nicht zum Auftrag, sinkt die Qualität.
## Mit Rohlingwechsler (Magazin) wählt die Maschine den passenden Rohling
## selbst; nur wenn keiner passt, fragt sie nach.


func _get_site_kind() -> WorkSite.Kind:
	return WorkSite.Kind.MILLING


func _begin_insert(player: Player) -> void:
	var workpiece: Workpiece = player.held
	var shade: String = _get_order_shade(workpiece)
	if processor.data.auto_select_material:
		var matching: MaterialData = OrderRules.find_matching_material(GameState.get_available_materials(), shade)
		if matching != null:
			player.take_held()
			_insert_with_material(workpiece, matching, shade)
			return
	EventBus.material_selection_requested.emit(
		GameState.get_available_materials(), shade, _on_material_selected.bind(player, workpiece, shade)
	)


func _on_material_selected(material: MaterialData, player: Player, workpiece: Workpiece, shade: String) -> void:
	# Abbruch oder der Spieler hält inzwischen etwas anderes
	if material == null or player.held != workpiece or not processor.can_accept(workpiece):
		return
	player.take_held()
	_insert_with_material(workpiece, material, shade)


## Mitarbeiter fräsen nur mit passendem Rohling.
func insert_by_staff(workpiece: Workpiece) -> bool:
	var shade: String = _get_order_shade(workpiece)
	var matching: MaterialData = OrderRules.find_matching_material(GameState.get_available_materials(), shade)
	if matching == null or not processor.can_accept(workpiece):
		return false
	_insert_with_material(workpiece, matching, shade)
	return true


func _insert_with_material(workpiece: Workpiece, material: MaterialData, shade: String) -> void:
	workpiece.material = material
	var penalty: int = OrderRules.get_material_penalty(shade, material)
	workpiece.reduce_quality(penalty)
	EventBus.material_used.emit(material)
	if penalty > 0:
		EventBus.notification_posted.emit(tr("MSG_WRONG_SHADE") % [material.shade, shade])
	insert_workpiece(workpiece)


## Wird gerade gefräst (Maschinenphase läuft)?
func is_milling() -> bool:
	return _get_milling_job() != null


## Fräser bricht: Der laufende Fräsauftrag ist verloren und beginnt mit einem
## neuen Rohling von vorn; ein neuer Fräser kostet Geld. Gibt die betroffene
## Auftragsnummer zurück (0, wenn gerade nichts gefräst wird).
func break_tool() -> int:
	var job: StationJob = _get_milling_job()
	if job == null:
		return 0
	job.manual_minutes_done = 0.0
	job.machine_minutes_done = 0.0
	if job.workpiece.material != null:
		EventBus.material_used.emit(job.workpiece.material)
	EventBus.expense_incurred.emit(processor.data.tool_cost)
	_refresh()
	return job.workpiece.order_id


func _get_milling_job() -> StationJob:
	for job: StationJob in processor.jobs:
		if not job.finished and not job.is_in_manual_phase() and job.machine_minutes_done > 0.0:
			return job
	return null


func _get_order_shade(workpiece: Workpiece) -> String:
	var order: Order = OrderManager.get_order(workpiece.order_id)
	return order.shade if order != null else ""

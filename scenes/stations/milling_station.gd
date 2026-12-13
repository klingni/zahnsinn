class_name MillingStation
extends Station
## CAM + Fräsmaschine: Vor dem Fräsen wählt der Spieler einen Rohling und
## platziert die Krone darin (Minispiel). Passt die Rohlingfarbe nicht zum
## Auftrag, sinkt die Qualität.
## Mit Rohlingwechsler (Magazin) wählt die Maschine den passenden Rohling
## selbst und platziert die Krone automatisch; nur wenn keiner passt, fragt sie nach.
##
## Der Fräser nutzt sich mit jedem Auftrag ab. Ein stumpfer Fräser kostet
## Qualität; ganz verschlissen bricht er. Wechseln kostet `tool_cost`.

## Verschleiß des eingesetzten Fräsers (0 = neu, 1 = hinüber).
var tool_wear: float = 0.0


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
	if material == null or not _can_still_insert(player, workpiece):
		return
	var step: StationData = processor.get_step_for(workpiece)
	# Mit Magazin platziert die CAM-Software selbst – kein Minispiel.
	if step.minigame == null or processor.data.auto_select_material:
		player.take_held()
		_insert_with_material(workpiece, material, shade)
		return
	_play_minigame(step.minigame, {Minigame.CONTEXT_MATERIAL_COLOR: material.preview_color}, func(score: float) -> void:
		if _can_still_insert(player, workpiece):
			player.take_held()
			_apply_minigame_result(_insert_with_material(workpiece, material, shade), step.minigame, score)
	)


## Mitarbeiter fräsen nur mit passendem Rohling und wechseln einen stumpfen Fräser vorher.
func insert_by_staff(workpiece: Workpiece) -> bool:
	var shade: String = _get_order_shade(workpiece)
	var matching: MaterialData = OrderRules.find_matching_material(GameState.get_available_materials(), shade)
	if matching == null or not processor.can_accept(workpiece):
		return false
	if tool_wear >= MinigameRules.TOOL_WEAR_WARNING:
		change_tool()
	_insert_with_material(workpiece, matching, shade)
	return true


func _insert_with_material(workpiece: Workpiece, material: MaterialData, shade: String) -> StationJob:
	workpiece.material = material
	var penalty: int = OrderRules.get_material_penalty(shade, material)
	workpiece.reduce_quality(penalty)
	EventBus.material_used.emit(material)
	if penalty > 0:
		EventBus.notification_posted.emit(tr("MSG_WRONG_SHADE") % [TextFormat.shade(material.shade), TextFormat.shade(shade)])
	return _insert_job(workpiece)


# --- Fräser ---

## Neuer Fräser: Verschleiß zurück auf 0, kostet Geld.
func change_tool() -> void:
	tool_wear = 0.0
	EventBus.expense_incurred.emit(processor.data.tool_cost)
	_refresh()


func _interact_empty_handed(_player: Player) -> void:
	if tool_wear > 0.0 and processor.data.tool_cost > 0:
		change_tool()
		EventBus.notification_posted.emit(tr("MSG_TOOL_CHANGED") % processor.data.tool_cost)


func _get_empty_hand_prompt() -> String:
	if tool_wear > 0.0 and processor.data.tool_cost > 0:
		return tr("PROMPT_ACTION") % (
			tr("MILLING_CHANGE_TOOL") % [processor.data.tool_cost, roundi(tool_wear * 100.0)]
		)
	return super._get_empty_hand_prompt()


## Fertig gefräst: Ein stumpfer Fräser hinterlässt eine raue, ungenaue
## Oberfläche. Danach nutzt er sich weiter ab – ganz verschlissen bricht er.
func _on_job_finished(job: StationJob) -> void:
	var data: StationData = processor.data
	if data.tool_wear_per_job > 0.0:
		job.workpiece.reduce_quality(MinigameRules.get_tool_wear_penalty(tool_wear, data.tool_wear_max_penalty))
		var before: float = tool_wear
		tool_wear += data.tool_wear_per_job
		if tool_wear >= MinigameRules.TOOL_WEAR_MAX:
			tool_wear = 0.0
			EventBus.expense_incurred.emit(data.tool_cost)
			EventBus.notification_posted.emit(tr("MSG_TOOL_WORN_OUT") % data.tool_cost)
			EventBus.sound_requested.emit(&"tool_break")
		elif before < MinigameRules.TOOL_WEAR_WARNING and tool_wear >= MinigameRules.TOOL_WEAR_WARNING:
			EventBus.notification_posted.emit(tr("MSG_TOOL_DULL") % roundi(tool_wear * 100.0))
	super._on_job_finished(job)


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
	EventBus.sound_requested.emit(&"tool_break")
	job.manual_minutes_done = 0.0
	job.machine_minutes_done = 0.0
	if job.workpiece.material != null:
		EventBus.material_used.emit(job.workpiece.material)
	change_tool()
	return job.workpiece.order_id


func _get_milling_job() -> StationJob:
	for job: StationJob in processor.jobs:
		if not job.finished and not job.is_in_manual_phase() and job.machine_minutes_done > 0.0:
			return job
	return null


func _get_order_shade(workpiece: Workpiece) -> String:
	var order: Order = OrderManager.get_order(workpiece.order_id)
	return order.shade if order != null else ""


# --- Speichern ---

func get_save_data() -> Dictionary:
	var save_data: Dictionary = super.get_save_data()
	save_data["tool_wear"] = tool_wear
	return save_data


func load_save_data(save_data: Dictionary, content: ContentData) -> void:
	super.load_save_data(save_data, content)
	tool_wear = clampf(float(save_data.get("tool_wear", 0.0)), 0.0, MinigameRules.TOOL_WEAR_MAX)

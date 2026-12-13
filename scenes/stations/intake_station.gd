class_name IntakeStation
extends Station
## Auftragseingang: Neue Aufträge annehmen. Nach kurzer Prüfung liegt der
## Scan samt Auftragszettel in einer Arbeitskiste bereit.
## Mit Auftrags-Autopilot werden Aufträge selbstständig angenommen.
## Kommt der Patient zur Farbnahme, bestimmt der Spieler die Farbe im
## Minispiel; nimmt jemand anderes den Auftrag an, erledigt er das nebenbei.

## Minispiel Farbnahme mit der Farbskala.
@export var shade_minigame: MinigameData
## Farbskala in Reihenfolge (Gruppen A, B, C, D wie bei der klassischen Skala).
@export var shade_scale: PackedStringArray = PackedStringArray()


func _ready() -> void:
	super._ready()
	EventBus.time_advanced.connect(_on_time_for_auto_accept)
	EventBus.orders_changed.connect(_try_auto_accept)
	EventBus.upgrades_changed.connect(_try_auto_accept)


func _get_site_kind() -> WorkSite.Kind:
	return WorkSite.Kind.INTAKE


## Nimmt den nächsten wartenden Auftrag an. Gibt false zurück, wenn es keinen
## gibt oder kein Platz frei ist. `by_player`: Der Spieler steht selbst am PC
## (dann macht er auch die Farbnahme).
func accept_order(by_player: bool = false) -> bool:
	if not is_available() or not processor.has_free_slot() or not OrderManager.has_waiting_order():
		return false
	var workpiece: Workpiece = OrderManager.accept_next_order()
	var job: StationJob = _insert_job(workpiece) if workpiece != null else null
	if job == null:
		return false
	var order: Order = OrderManager.get_order(workpiece.order_id)
	if order != null and order.needs_shade_taking():
		_take_shade(order, job, by_player)
	return true


func _interact_empty_handed(_player: Player) -> void:
	accept_order(true)


## Farbnahme: Der Spieler vergleicht den Zahn des Patienten mit der Farbskala.
## Eine falsch bestimmte Farbe wird so gefertigt – und passt dann nicht.
## Bricht der Spieler ab, übernimmt eine Kollegin (mittleres Ergebnis).
func _take_shade(order: Order, job: StationJob, by_player: bool) -> void:
	if not by_player or shade_minigame == null:
		order.shade_taken = true
		EventBus.orders_changed.emit()
		return
	var context: Dictionary = {
		Minigame.CONTEXT_ACTUAL_SHADE: order.shade, Minigame.CONTEXT_SHADE_SCALE: shade_scale,
	}
	_play_minigame(shade_minigame, context, func(score: float) -> void:
		_on_shade_taken(order, job, score, str(context.get(Minigame.CONTEXT_CHOSEN_SHADE, order.shade)))
	, true)


func _on_shade_taken(order: Order, job: StationJob, score: float, chosen: String) -> void:
	if order.shade_taken:
		return
	order.shade_taken = true
	if score != NO_MINIGAME:
		order.shade = chosen
	_apply_minigame_result(job, shade_minigame, score)
	EventBus.orders_changed.emit()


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

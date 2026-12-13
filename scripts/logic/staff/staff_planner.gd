class_name StaffPlanner
extends RefCounted
## Entscheidet, was ein Mitarbeiter als Nächstes tut – reine Logik, ohne Szene testbar.
##
## Regeln:
## - Gearbeitet wird nur an Stationen, die die Qualifikation erlaubt.
## - Dringendes zuerst: Eilaufträge, dann der früheste Liefertermin.
## - Ein Werkstück wird nur abgeholt, wenn es gleich irgendwo weitergehen kann.
## - An einer Station mit Handarbeit arbeitet höchstens ein Mitarbeiter.

## Liefert den Auftrag zu einer ID (oder null): `func(order_id: int) -> Order`.
var get_order: Callable
## Gibt es Aufträge, die am Eingang angenommen werden können?
var has_waiting_order: Callable
var available_materials: Array[MaterialData] = []
var sites: Array[WorkSite] = []

## Nimmt ein Auftrag an, bekommt er diese Dringlichkeit (niedriger = dringender).
const URGENCY_NEW_ORDER: float = 1.0e12
## Eilaufträge werden um diesen Betrag (in Minuten) vorgezogen.
const RUSH_BONUS: float = 1.0e9


func _init(p_get_order: Callable, p_has_waiting_order: Callable) -> void:
	get_order = p_get_order
	has_waiting_order = p_has_waiting_order


## Nächste Aufgabe für einen Mitarbeiter, der `held` trägt (oder nichts).
func plan(worker_id: int, employee_type: EmployeeTypeData, held: Workpiece, from: Vector3) -> StaffTask:
	if held != null:
		var target: WorkSite = find_delivery_site(worker_id, employee_type, held, from)
		if target != null:
			return StaffTask.new(StaffTask.Kind.DELIVER, target)
		return StaffTask.new()

	var best: StaffTask = StaffTask.new()
	var best_urgency: float = INF
	var best_distance: float = INF
	for site: WorkSite in sites:
		if not site.available:
			continue
		var distance: float = from.distance_squared_to(site.position)
		var candidates: Array[StaffTask] = _get_candidates(worker_id, employee_type, site, from)
		for task: StaffTask in candidates:
			var urgency: float = _get_task_urgency(task)
			if urgency < best_urgency or (is_equal_approx(urgency, best_urgency) and distance < best_distance):
				best = task
				best_urgency = urgency
				best_distance = distance
	return best


## Station, an der der Mitarbeiter das Werkstück jetzt einlegen kann (nächstgelegene).
func find_delivery_site(worker_id: int, employee_type: EmployeeTypeData, workpiece: Workpiece, from: Vector3) -> WorkSite:
	var best: WorkSite = null
	var best_distance: float = INF
	for site: WorkSite in sites:
		if not can_deliver_to(worker_id, employee_type, workpiece, site):
			continue
		var distance: float = from.distance_squared_to(site.position)
		if distance < best_distance:
			best = site
			best_distance = distance
	return best


func can_deliver_to(worker_id: int, employee_type: EmployeeTypeData, workpiece: Workpiece, site: WorkSite) -> bool:
	if not site.available or not employee_type.can_work_at(site.get_station_id()):
		return false
	if not site.processor.can_accept(workpiece):
		return false
	# An Stationen mit Handarbeit muss der Platz frei sein, weil der Mitarbeiter dort gleich arbeitet.
	if site.processor.needs_operator_for(workpiece) and not site.is_free_for(worker_id):
		return false
	if site.kind == WorkSite.Kind.MILLING:
		return get_material_for(workpiece) != null
	return true


## Passender Rohling für das Werkstück (oder null, wenn die Farbe fehlt).
func get_material_for(workpiece: Workpiece) -> MaterialData:
	var order: Order = get_order.call(workpiece.order_id) as Order
	if order == null:
		return null
	return OrderRules.find_matching_material(available_materials, order.shade)


func _get_candidates(worker_id: int, employee_type: EmployeeTypeData, site: WorkSite, from: Vector3) -> Array[StaffTask]:
	var result: Array[StaffTask] = []
	var allowed: bool = employee_type.can_work_at(site.get_station_id())
	var site_free: bool = site.is_free_for(worker_id)
	# Liegengebliebene Handarbeit (z. B. vom Spieler eingelegt)
	if allowed and site_free and site.processor.is_manual_work_ready():
		for job: StationJob in site.processor.jobs:
			if job.is_in_manual_phase():
				result.append(StaffTask.new(StaffTask.Kind.OPERATE, site, job))
				break
	# Fertige Werkstücke, die gleich weitergehen können
	for job: StationJob in site.processor.jobs:
		if not job.finished or (job.reserved_by != 0 and job.reserved_by != worker_id):
			continue
		if find_delivery_site(worker_id, employee_type, job.workpiece, from) != null:
			result.append(StaffTask.new(StaffTask.Kind.PICK_UP, site, job))
	# Neuen Auftrag annehmen
	if (
		site.kind == WorkSite.Kind.INTAKE and allowed and site_free
		and not site.processor.data.auto_accept_orders
		and site.processor.has_free_slot() and bool(has_waiting_order.call())
	):
		result.append(StaffTask.new(StaffTask.Kind.ACCEPT_ORDER, site))
	return result


func _get_task_urgency(task: StaffTask) -> float:
	if task.kind == StaffTask.Kind.ACCEPT_ORDER or task.job == null:
		return URGENCY_NEW_ORDER
	var order: Order = get_order.call(task.job.workpiece.order_id) as Order
	if order == null:
		return URGENCY_NEW_ORDER
	var urgency: float = float(order.deadline)
	if order.is_rush:
		urgency -= RUSH_BONUS
	return urgency

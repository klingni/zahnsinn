extends GutTest
## Mitarbeiter-Planung: Wer macht was als Nächstes?

const CONTENT: ContentData = preload("res://data/content.tres")
const CROWN: OrderTypeData = preload("res://data/order_types/zirconia_crown.tres")

var _orders: Dictionary[int, Order] = {}
var _waiting: bool = false
var _planner: StaffPlanner
var _sites: Dictionary[StringName, WorkSite] = {}
var apprentice: EmployeeTypeData
var journeyman: EmployeeTypeData
var master: EmployeeTypeData


func before_each() -> void:
	_orders.clear()
	_waiting = false
	apprentice = CONTENT.find_employee_type(&"apprentice")
	journeyman = CONTENT.find_employee_type(&"journeyman")
	master = CONTENT.find_employee_type(&"master")
	_planner = StaffPlanner.new(func(id: int) -> Order: return _orders.get(id), func() -> bool: return _waiting)
	_planner.available_materials = CONTENT.get_available_materials([])
	_sites.clear()
	var x: float = 0.0
	for station_name: String in ["intake", "cad", "milling", "finishing", "sintering", "glazing", "shipping"]:
		var data: StationData = load("res://data/stations/%s.tres" % station_name) as StationData
		var kind: WorkSite.Kind = WorkSite.Kind.PROCESS
		if station_name == "intake":
			kind = WorkSite.Kind.INTAKE
		elif station_name == "milling":
			kind = WorkSite.Kind.MILLING
		var site: WorkSite = WorkSite.new(StationProcessor.new(data), kind)
		site.position = Vector3(x, 0.0, 0.0)
		x += 2.0
		_sites[data.id] = site
		_planner.sites.append(site)


func _add_order(id: int, shade: String = "A2", deadline: int = 2000, is_rush: bool = false) -> Order:
	var order: Order = Order.new()
	order.id = id
	order.order_type = CROWN
	order.practice = CONTENT.practices[0]
	order.shade = shade
	order.deadline = deadline
	order.is_rush = is_rush
	_orders[id] = order
	return order


func _workpiece(id: int, state: Workpiece.State) -> Workpiece:
	var w: Workpiece = Workpiece.new(id, CROWN)
	w.state = state
	return w


## Legt ein Werkstück an einer Station ab und bearbeitet es fertig.
func _finished_at(station_id: StringName, workpiece: Workpiece) -> StationJob:
	var site: WorkSite = _sites[station_id]
	var job: StationJob = site.processor.insert(workpiece)
	site.processor.advance(site.processor.data.get_total_minutes(), 1.0)
	assert_true(job.finished)
	return job


func test_idle_without_work() -> void:
	assert_eq(_planner.plan(1, journeyman, null, Vector3.ZERO).kind, StaffTask.Kind.WAIT)


func test_accepts_new_order_at_intake() -> void:
	_waiting = true
	var task: StaffTask = _planner.plan(1, apprentice, null, Vector3.ZERO)
	assert_eq(task.kind, StaffTask.Kind.ACCEPT_ORDER)
	assert_eq(task.site, _sites[&"intake"])


func test_apprentice_leaves_scan_for_cad_to_others() -> void:
	_add_order(1)
	_finished_at(&"intake", _workpiece(1, Workpiece.State.NONE))
	assert_eq(_planner.plan(1, apprentice, null, Vector3.ZERO).kind, StaffTask.Kind.WAIT, "Azubi darf nicht konstruieren")
	var task: StaffTask = _planner.plan(2, journeyman, null, Vector3.ZERO)
	assert_eq(task.kind, StaffTask.Kind.PICK_UP)
	assert_eq(task.site, _sites[&"intake"])


func test_delivers_to_next_station() -> void:
	_add_order(1)
	var task: StaffTask = _planner.plan(1, apprentice, _workpiece(1, Workpiece.State.MILLED), Vector3.ZERO)
	assert_eq(task.kind, StaffTask.Kind.DELIVER)
	assert_eq(task.site, _sites[&"finishing"])


func test_rush_order_goes_first() -> void:
	_add_order(1, "A2", 500)
	_add_order(2, "A2", 900, true)
	_finished_at(&"intake", _workpiece(1, Workpiece.State.NONE))
	_finished_at(&"milling", _workpiece(2, Workpiece.State.DESIGN))
	var task: StaffTask = _planner.plan(1, journeyman, null, Vector3.ZERO)
	assert_eq(task.job.workpiece.order_id, 2, "Eilauftrag zuerst")


func test_earlier_deadline_goes_first() -> void:
	_add_order(1, "A2", 900)
	_add_order(2, "A2", 500)
	_finished_at(&"intake", _workpiece(1, Workpiece.State.NONE))
	_finished_at(&"milling", _workpiece(2, Workpiece.State.DESIGN))
	assert_eq(_planner.plan(1, journeyman, null, Vector3.ZERO).job.workpiece.order_id, 2)


func test_operates_pending_manual_work() -> void:
	_add_order(1)
	_sites[&"cad"].processor.insert(_workpiece(1, Workpiece.State.SCAN))
	var task: StaffTask = _planner.plan(1, journeyman, null, Vector3.ZERO)
	assert_eq(task.kind, StaffTask.Kind.OPERATE)
	assert_eq(task.site, _sites[&"cad"])
	assert_eq(_planner.plan(2, apprentice, null, Vector3.ZERO).kind, StaffTask.Kind.WAIT)


func test_reserved_site_is_left_alone() -> void:
	_add_order(1)
	_sites[&"cad"].processor.insert(_workpiece(1, Workpiece.State.SCAN))
	_sites[&"cad"].reserved_by = 7
	assert_eq(_planner.plan(1, journeyman, null, Vector3.ZERO).kind, StaffTask.Kind.WAIT)


func test_reserved_job_is_left_alone() -> void:
	_add_order(1)
	var job: StationJob = _finished_at(&"intake", _workpiece(1, Workpiece.State.NONE))
	job.reserved_by = 7
	assert_eq(_planner.plan(1, journeyman, null, Vector3.ZERO).kind, StaffTask.Kind.WAIT)
	assert_eq(_planner.plan(7, journeyman, null, Vector3.ZERO).kind, StaffTask.Kind.PICK_UP)


func test_no_pick_up_when_next_station_is_busy() -> void:
	_add_order(1)
	_add_order(2)
	_sites[&"cad"].processor.insert(_workpiece(2, Workpiece.State.SCAN))
	_sites[&"cad"].reserved_by = 7
	_finished_at(&"intake", _workpiece(1, Workpiece.State.NONE))
	assert_eq(_planner.plan(1, journeyman, null, Vector3.ZERO).kind, StaffTask.Kind.WAIT, "CAD-Platz besetzt")


func test_no_milling_without_matching_blank() -> void:
	_add_order(1, "B2")
	assert_null(
		_planner.find_delivery_site(1, journeyman, _workpiece(1, Workpiece.State.DESIGN), Vector3.ZERO),
		"B2 gibt es erst mit Rohling-Lager"
	)
	_planner.available_materials = CONTENT.materials
	assert_eq(
		_planner.find_delivery_site(1, journeyman, _workpiece(1, Workpiece.State.DESIGN), Vector3.ZERO),
		_sites[&"milling"]
	)


func test_auto_intake_needs_nobody() -> void:
	_waiting = true
	var data: StationData = _sites[&"intake"].processor.data.duplicate() as StationData
	data.auto_accept_orders = true
	_sites[&"intake"].processor.set_data(data)
	assert_eq(_planner.plan(1, apprentice, null, Vector3.ZERO).kind, StaffTask.Kind.WAIT)


func test_nearest_delivery_site_wins() -> void:
	var far: WorkSite = WorkSite.new(StationProcessor.new(load("res://data/stations/finishing.tres") as StationData))
	far.position = Vector3(100.0, 0.0, 0.0)
	_planner.sites.append(far)
	_add_order(1)
	var task: StaffTask = _planner.plan(1, apprentice, _workpiece(1, Workpiece.State.MILLED), Vector3(90.0, 0.0, 0.0))
	assert_eq(task.site, far)


func test_employee_types() -> void:
	assert_true(apprentice.can_work_at(&"finishing"))
	assert_false(apprentice.can_work_at(&"cad"))
	assert_false(apprentice.can_work_at(&"shipping"))
	assert_true(journeyman.can_work_at(&"shipping"))
	assert_gt(master.work_speed, journeyman.work_speed)
	assert_lt(apprentice.work_speed, journeyman.work_speed)
	assert_lt(master.quality_penalty_per_craft_step, journeyman.quality_penalty_per_craft_step)

extends GutTest
## Bearbeitungslogik der Stationen.

const CROWN: OrderTypeData = preload("res://data/order_types/zirconia_crown.tres")
const CAD: StationData = preload("res://data/stations/cad.tres")
const MILLING: StationData = preload("res://data/stations/milling.tres")
const SINTERING: StationData = preload("res://data/stations/sintering.tres")
const SINTER_SPEED: UpgradeData = preload("res://data/upgrades/sinter_speed.tres")
const MILL_MAGAZINE: UpgradeData = preload("res://data/upgrades/mill_magazine.tres")


func _make_workpiece(state: Workpiece.State, order_id: int = 1) -> Workpiece:
	var w: Workpiece = Workpiece.new(order_id, CROWN)
	w.state = state
	return w


func test_accepts_only_matching_input_state() -> void:
	var p: StationProcessor = StationProcessor.new(CAD)
	assert_false(p.can_accept(_make_workpiece(Workpiece.State.MILLED)))
	assert_true(p.can_accept(_make_workpiece(Workpiece.State.SCAN)))


func test_manual_work_needs_operator() -> void:
	var p: StationProcessor = StationProcessor.new(CAD)
	p.insert(_make_workpiece(Workpiece.State.SCAN))
	p.advance(CAD.manual_minutes * 2.0, 0.0)
	assert_false(p.has_finished_job(), "Ohne Bediener keine Handarbeit")
	p.advance(CAD.manual_minutes, 1.0)
	assert_true(p.has_finished_job())
	var w: Workpiece = p.take_finished()
	assert_eq(w.state, Workpiece.State.DESIGN)


func test_machine_runs_without_operator() -> void:
	var p: StationProcessor = StationProcessor.new(MILLING)
	p.insert(_make_workpiece(Workpiece.State.DESIGN))
	p.advance(MILLING.manual_minutes, 1.0)
	assert_false(p.has_finished_job())
	assert_false(p.is_operator_needed(), "Nach der CAM-Vorbereitung fräst die Maschine allein")
	p.advance(MILLING.machine_minutes, 0.0)
	assert_true(p.has_finished_job())
	assert_eq(p.take_finished().state, Workpiece.State.MILLED)


func test_leftover_minutes_flow_into_machine_phase() -> void:
	var p: StationProcessor = StationProcessor.new(MILLING)
	p.insert(_make_workpiece(Workpiece.State.DESIGN))
	p.advance(MILLING.get_total_minutes(), 1.0)
	assert_true(p.has_finished_job())


func test_progress() -> void:
	var p: StationProcessor = StationProcessor.new(SINTERING)
	var job: StationJob = p.insert(_make_workpiece(Workpiece.State.FINISHED_GREEN))
	p.advance(SINTERING.machine_minutes / 2.0, 0.0)
	assert_almost_eq(job.get_progress(), 0.5, 0.001)


func test_capacity() -> void:
	var p: StationProcessor = StationProcessor.new(SINTERING)
	for i: int in SINTERING.capacity:
		assert_not_null(p.insert(_make_workpiece(Workpiece.State.FINISHED_GREEN, i + 1)))
	assert_false(p.has_free_slot())
	assert_null(p.insert(_make_workpiece(Workpiece.State.FINISHED_GREEN, 99)))


func test_operator_works_on_one_job_at_a_time() -> void:
	var data: StationData = CAD.duplicate()
	data.capacity = 2
	var p: StationProcessor = StationProcessor.new(data)
	var first: StationJob = p.insert(_make_workpiece(Workpiece.State.SCAN, 1))
	var second: StationJob = p.insert(_make_workpiece(Workpiece.State.SCAN, 2))
	p.advance(data.manual_minutes, 1.0)
	assert_true(first.finished)
	assert_false(second.finished)


func test_job_finished_signal() -> void:
	var p: StationProcessor = StationProcessor.new(SINTERING)
	watch_signals(p)
	p.insert(_make_workpiece(Workpiece.State.FINISHED_GREEN))
	p.advance(SINTERING.machine_minutes, 0.0)
	assert_signal_emitted(p, "job_finished")


func test_take_finished_frees_slot() -> void:
	var p: StationProcessor = StationProcessor.new(CAD)
	p.insert(_make_workpiece(Workpiece.State.SCAN))
	p.advance(CAD.manual_minutes, 1.0)
	p.take_finished()
	assert_true(p.has_free_slot())
	assert_null(p.take_finished())


func test_machine_minutes_reported_once_per_batch() -> void:
	var p: StationProcessor = StationProcessor.new(SINTERING)
	p.insert(_make_workpiece(Workpiece.State.FINISHED_GREEN, 1))
	p.insert(_make_workpiece(Workpiece.State.FINISHED_GREEN, 2))
	assert_almost_eq(p.advance(10.0, 0.0), 10.0, 0.001, "Ofen läuft einmal, nicht pro Krone")


func test_no_machine_minutes_during_manual_work() -> void:
	var p: StationProcessor = StationProcessor.new(CAD)
	p.insert(_make_workpiece(Workpiece.State.SCAN))
	assert_eq(p.advance(5.0, 1.0), 0.0)


func test_faster_data_finishes_running_job() -> void:
	var p: StationProcessor = StationProcessor.new(SINTERING)
	var job: StationJob = p.insert(_make_workpiece(Workpiece.State.FINISHED_GREEN))
	p.advance(SINTERING.machine_minutes * SINTER_SPEED.machine_speed_factor + 1.0, 0.0)
	assert_false(job.finished)
	p.apply_upgrades(SINTERING, [SINTER_SPEED])
	assert_true(job.finished, "Nach dem Speed-Upgrade ist die Krone schon fertig")
	assert_eq(job.workpiece.state, Workpiece.State.SINTERED)


func test_restore_job_keeps_progress() -> void:
	var p: StationProcessor = StationProcessor.new(MILLING)
	var job: StationJob = p.restore_job(_make_workpiece(Workpiece.State.DESIGN), 5.0, 10.0, false)
	assert_false(job.is_in_manual_phase())
	p.advance(MILLING.machine_minutes - 10.0, 0.0)
	assert_true(p.has_finished_job())


func test_slower_operator_needs_more_time() -> void:
	var p: StationProcessor = StationProcessor.new(CAD)
	p.insert(_make_workpiece(Workpiece.State.SCAN))
	p.advance(CAD.manual_minutes, 0.5)
	assert_false(p.has_finished_job(), "Halbes Tempo: erst zur Hälfte fertig")
	p.advance(CAD.manual_minutes, 0.5)
	assert_true(p.has_finished_job())


func test_faster_operator_leaves_time_for_machine() -> void:
	var p: StationProcessor = StationProcessor.new(MILLING)
	p.insert(_make_workpiece(Workpiece.State.DESIGN))
	# Doppeltes Tempo: Einspannen in der halben Zeit, Rest läuft schon an der Maschine
	p.advance(MILLING.manual_minutes, 2.0)
	assert_almost_eq(p.jobs[0].machine_minutes_done, MILLING.manual_minutes / 2.0, 0.001)


func test_manual_phase_completed_signal() -> void:
	var p: StationProcessor = StationProcessor.new(MILLING)
	p.insert(_make_workpiece(Workpiece.State.DESIGN))
	watch_signals(p)
	p.advance(MILLING.manual_minutes, 1.0)
	assert_signal_emit_count(p, "manual_phase_completed", 1)
	p.advance(MILLING.machine_minutes, 1.0)
	assert_signal_emit_count(p, "manual_phase_completed", 1)


func test_sequential_processes_one_after_another() -> void:
	var p: StationProcessor = StationProcessor.new(MILLING)
	p.apply_upgrades(MILLING, [MILL_MAGAZINE])
	var data: StationData = p.data
	assert_true(data.sequential)
	assert_eq(data.manual_minutes, 0.0, "Magazin: kein Einspannen")
	for i: int in 3:
		p.insert(_make_workpiece(Workpiece.State.DESIGN, i + 1))
	var machine: float = p.advance(data.machine_minutes * 1.5, 0.0)
	assert_almost_eq(machine, data.machine_minutes * 1.5, 0.001, "Strom läuft durchgehend")
	assert_true(p.jobs[0].finished)
	assert_almost_eq(p.jobs[1].get_progress(), 0.5, 0.001)
	assert_eq(p.jobs[2].get_progress(), 0.0, "Drittes wartet im Magazin")


func test_take_job_takes_specific_workpiece() -> void:
	var data: StationData = SINTERING.duplicate() as StationData
	var p: StationProcessor = StationProcessor.new(data)
	p.insert(_make_workpiece(Workpiece.State.FINISHED_GREEN, 1))
	p.insert(_make_workpiece(Workpiece.State.FINISHED_GREEN, 2))
	p.advance(data.machine_minutes, 0.0)
	var second: StationJob = p.jobs[1]
	assert_eq(p.take_job(second).order_id, 2)
	assert_null(p.take_job(second), "Schon entnommen")
	assert_eq(p.jobs.size(), 1)


func test_station_accepts_variant_step_with_own_times() -> void:
	var variant: StationData = CAD.duplicate() as StationData
	variant.manual_minutes = CAD.manual_minutes * 2.0
	var t: OrderTypeData = OrderTypeData.new()
	t.steps = [variant]
	var w: Workpiece = Workpiece.new(1, t)
	w.state = Workpiece.State.SCAN
	var p: StationProcessor = StationProcessor.new(CAD)
	var job: StationJob = p.insert(w)
	assert_not_null(job, "Gleiche Stations-ID: Variante wird angenommen")
	p.advance(CAD.manual_minutes, 1.0)
	assert_false(job.finished, "Variante dauert doppelt so lange")
	p.advance(CAD.manual_minutes, 1.0)
	assert_true(job.finished)


func test_station_rejects_step_of_other_station() -> void:
	var p: StationProcessor = StationProcessor.new(SINTERING)
	assert_false(p.can_accept(_make_workpiece(Workpiece.State.SCAN)))
	assert_null(p.get_step_for(_make_workpiece(Workpiece.State.SCAN)))

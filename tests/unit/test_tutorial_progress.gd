extends GutTest
## Fortschritt der Anleitung, ohne Szene.

const TUTORIAL: TutorialData = preload("res://data/tutorial/crown_tutorial.tres")


func test_starts_at_first_step() -> void:
	var progress: TutorialProgress = TutorialProgress.new(TUTORIAL)
	assert_eq(progress.step_index, 0)
	assert_eq(progress.get_current_step().target_station, &"intake")


func test_advances_with_order_state() -> void:
	var progress: TutorialProgress = TutorialProgress.new(TUTORIAL)
	assert_false(progress.update(Workpiece.State.NONE), "Angenommen, aber noch kein Scan")
	assert_true(progress.update(Workpiece.State.SCAN))
	assert_eq(progress.get_current_step().target_station, &"cad")


func test_skips_steps_the_player_already_did() -> void:
	var progress: TutorialProgress = TutorialProgress.new(TUTORIAL)
	progress.update(Workpiece.State.SINTERED)
	assert_eq(progress.get_current_step().target_station, &"glazing")


func test_last_step_waits_for_day_end() -> void:
	var progress: TutorialProgress = TutorialProgress.new(TUTORIAL)
	progress.update(Workpiece.State.SHIPPED)
	assert_false(progress.is_finished())
	assert_true(progress.get_current_step().wait_for_day_end)
	assert_true(progress.on_day_ended())
	assert_true(progress.is_finished())
	assert_null(progress.get_current_step())


func test_day_end_does_not_skip_work_steps() -> void:
	var progress: TutorialProgress = TutorialProgress.new(TUTORIAL)
	progress.update(Workpiece.State.DESIGN)
	assert_false(progress.on_day_ended())
	assert_eq(progress.get_current_step().target_station, &"milling")


func test_saved_step_out_of_range_counts_as_finished() -> void:
	var progress: TutorialProgress = TutorialProgress.new(TUTORIAL, 99)
	assert_true(progress.is_finished())


func test_every_target_station_exists_in_route() -> void:
	var ids: Array[StringName] = []
	for step: StationData in TUTORIAL.order_type.get_route(false):
		ids.append(step.id)
	for step: TutorialStepData in TUTORIAL.steps:
		if not step.target_station.is_empty():
			assert_true(ids.has(step.target_station), "%s ist kein Schritt der Krone" % step.target_station)

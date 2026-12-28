extends GameSceneTest
## Handgriffe am Modellplatz: bohren, Pins setzen, sägen, Grenze freilegen.

const FRAME: float = 1.0 / 30.0


func _run(bench: BenchMinigame, seconds: float) -> void:
	for i: int in roundi(seconds / FRAME):
		bench._process(FRAME)


func _open_drill() -> PinDrillMinigame:
	add_waiting_order("A2", false, null, true)
	take_scan()
	process_held_at(station("DisinfectionStation"))
	station("ModelStation").interact(player)
	return minigame_host().get_game() as PinDrillMinigame


func _open_saw() -> SawMinigame:
	_open_drill()
	finish_minigame()
	work_at(station("ModelStation"), 60.0)
	process_held_at(station("PlasterStation"))
	process_held_at(station("TrimmerStation"))
	station("ModelStation").interact(player)
	return minigame_host().get_game() as SawMinigame


func _drill_at(drill: PinDrillMinigame, point: Vector2) -> void:
	drill.aim = point
	drill.set_holding(true)
	_run(drill, 1.5)
	drill.set_holding(false)
	_run(drill, 0.4)


func test_drill_all_holes_and_set_pins_there() -> void:
	var drill: PinDrillMinigame = _open_drill()
	assert_not_null(drill, "Pinnen beginnt mit dem Bohren")
	_drill_at(drill, Vector2(0.0, 0.0))
	assert_eq(drill.get_drilled_count(), 0, "Neben dem Zahnbogen wird nicht gebohrt")
	var shifted: Vector2 = Vector2(0.001, 0.0)
	for i: int in drill._targets.size():
		_drill_at(drill, drill._targets[i] + shifted)
	assert_eq(drill.get_drilled_count(), 6)
	_run(drill, PinDrillMinigame.END_SECONDS + 0.2)
	var pins: PinSetMinigame = minigame_host().get_game() as PinSetMinigame
	assert_not_null(pins, "Danach kommen die Pins")
	var ideal: Vector2 = SawProps.get_plate_point(SawModelRules.get_pin_positions()[0])
	assert_true(pins._holes[0].is_equal_approx(ideal + shifted), "Pins gehören in die wirklich gebohrten Löcher")


func test_plate_is_locked_while_drill_is_inside() -> void:
	var drill: PinDrillMinigame = _open_drill()
	drill.aim = drill._targets[0]
	drill.set_holding(true)
	_run(drill, 0.5)
	assert_lt(drill._tip, 0.0)
	drill.drag(Vector2(100, 0))
	assert_eq(drill.aim, drill._targets[0])


func test_pin_beside_hole_slips() -> void:
	_open_drill()
	minigame_host().get_game()._finish(1.0)
	var pins: PinSetMinigame = minigame_host().get_game() as PinSetMinigame
	_run(pins, PinSetMinigame.FETCH_SECONDS + 0.1)
	assert_false(pins.is_over_hole(), "Die Hand kommt nie genau über dem Loch an")
	pins.set_holding(true)
	_run(pins, 1.0)
	assert_eq(pins.get_set_count(), 0)
	assert_eq(pins._slips, 1, "Ein Versuch, ein Abrutscher")
	pins.set_holding(false)
	_run(pins, 0.3)
	pins.offset = Vector2.ZERO
	pins.set_holding(true)
	_run(pins, 0.8)
	assert_eq(pins.get_set_count(), 1)
	assert_almost_eq(pins._scores[0], 0.75, 0.001)


func test_all_pins_finish_the_step() -> void:
	_open_drill()
	minigame_host().get_game()._finish(1.0)
	var pins: PinSetMinigame = minigame_host().get_game() as PinSetMinigame
	var guard: int = 0
	while not pins.is_complete() and guard < 20:
		_run(pins, PinSetMinigame.FETCH_SECONDS + 0.1)
		pins.offset = Vector2.ZERO
		pins.set_holding(true)
		_run(pins, 0.6)
		pins.set_holding(false)
		_run(pins, PinSetMinigame.SEATED_SECONDS)
		guard += 1
	_run(pins, PinSetMinigame.END_SECONDS + 0.1)
	assert_false(minigame_host().is_open())
	assert_false(player.is_holding(), "Arbeit liegt am Modellplatz")


func test_two_clean_cuts_free_the_die() -> void:
	var saw: SawMinigame = _open_saw()
	assert_not_null(saw)
	saw.confirm()
	assert_eq(saw.cut_index, 0, "Ohne Schnitt geht es nicht weiter")
	for cut: int in 2:
		assert_ne(saw.offset, 0.0)
		saw.offset = 0.0
		saw.set_holding(true)
		var guard: int = 0
		while not saw.is_at_plate() and guard < 1000:
			saw._process(FRAME)
			guard += 1
		saw.confirm()
		_run(saw, SawMinigame.TURN_SECONDS + 0.1 if cut == 0 else 0.0)
	assert_almost_eq(MinigameData.combine_scores(saw._scores), 1.0, 0.01)
	_run(saw, SawMinigame.LIFT_SECONDS + 0.1)
	assert_true(minigame_host().get_game() is ExposeMarginMinigame)


func test_sawing_into_plate_or_die_costs_points() -> void:
	var saw: SawMinigame = _open_saw()
	saw.offset = 0.0
	saw.set_holding(true)
	saw.drag(Vector2(0, 100))
	_run(saw, 10.0)
	assert_true(saw.is_at_plate())
	assert_lt(saw.get_cut_score(), 0.5, "In die Platte gesägt")
	saw.depth = SawMinigame.FULL_DEPTH
	saw.offset = -0.004
	assert_eq(saw.get_cut_score(), 0.0, "Beim ersten Schnitt liegt der Stumpf links")
	saw.offset = 0.004
	assert_gt(saw.get_cut_score(), 0.0)


func test_exposing_margin_turns_and_trims() -> void:
	_open_saw()
	minigame_host().get_game()._finish(1.0)
	var margin: ExposeMarginMinigame = minigame_host().get_game() as ExposeMarginMinigame
	assert_eq(margin.get_exposed_share(), 0.0)
	margin.set_holding(true)
	_run(margin, 12.0)
	assert_true(margin.is_damaged(), "Auf einer Stelle bleiben verletzt die Grenze")
	margin.simulation = TrimSimulation.create_random(RandomNumberGenerator.new(), 2.0, 2.0)
	for i: int in 400:
		margin.turn(TAU / 100.0)
		margin._process(FRAME)
		if margin.get_exposed_share() >= 1.0:
			break
	assert_eq(margin.get_exposed_share(), 1.0)
	margin.confirm()
	assert_false(minigame_host().is_open())

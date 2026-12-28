extends GameSceneTest
## Handgriffe in 3D: Arbeitsansicht am Gipsplatz, Eingaben und Rückkehr.

const FRAME: float = 1.0 / 30.0

var _touch_before: String


func before_each() -> void:
	_touch_before = Settings.touch_controls
	Settings.touch_controls = "off"
	await super.before_each()


func after_each() -> void:
	Settings.touch_controls = _touch_before
	await super.after_each()


func _open_water() -> PlasterMixMinigame:
	add_waiting_order("A2", false, null, true)
	take_scan()
	process_held_at(station("DisinfectionStation"))
	process_held_at(station("ModelStation"))
	station("PlasterStation").interact(player)
	return minigame_host().get_game() as PlasterMixMinigame


func _press(action: StringName, pressed: bool = true) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	(minigame_host().get_game() as BenchMinigame)._unhandled_input(event)


func _open_weigh() -> PowderWeighMinigame:
	_open_water()
	var host: MinigameHost = minigame_host()
	while host.is_open() and not host.get_game() is PowderWeighMinigame:
		host.get_game()._finish(1.0)
	return host.get_game() as PowderWeighMinigame


func test_bench_takes_over_camera_and_returns_it() -> void:
	var own: Camera3D = game.get_viewport().get_camera_3d()
	_open_water()
	var tools: Node3D = station("PlasterStation").bench_tools
	assert_ne(game.get_viewport().get_camera_3d(), own, "Eigene Kamera am Tisch")
	assert_false(tools.visible, "Tischwerkzeuge sind durch bewegliche ersetzt")
	assert_false(player.input_enabled)
	_press(&"drop")
	assert_false(minigame_host().is_open(), "[Q] geht vom Tisch weg")
	assert_true(player.is_holding(), "Nichts eingelegt")
	assert_true(tools.visible)
	assert_true(player.input_enabled)
	await wait_seconds(BenchView.LEAVE_SECONDS + 0.3)
	assert_eq(game.get_viewport().get_camera_3d(), own, "Kamera wieder beim Spieler")


func test_camera_stays_at_bench_between_stages() -> void:
	var water: PlasterMixMinigame = _open_water()
	var view: BenchView = water.view
	water.mix()
	assert_eq((minigame_host().get_game() as BenchMinigame).view, view)


func test_holding_pours_and_tilt_controls_speed() -> void:
	var water: PlasterMixMinigame = _open_water()
	_press(&"bench_confirm")
	assert_eq(minigame_host().get_stage_index(), 0, "Leerer Messzylinder ist nicht fertig")
	_press(&"interact")
	for i: int in 30:
		water._process(FRAME)
	var slow: float = water.water_ml
	assert_gt(slow, 0.0)
	water.drag(Vector2(0, 400))
	for i: int in 30:
		water._process(FRAME)
	assert_gt(water.water_ml - slow, slow, "Stärker gekippt läuft es schneller")
	_press(&"interact", false)
	for i: int in 30:
		water._process(FRAME)
	var after: float = water.water_ml
	water._process(FRAME)
	assert_eq(water.water_ml, after, "Losgelassen läuft nichts mehr")
	_press(&"bench_confirm")
	assert_eq(minigame_host().get_stage_index(), 1)


func test_scoop_trickle_and_take_back() -> void:
	var weigh: PowderWeighMinigame = _open_weigh()
	weigh.load_scoop()
	var loaded: float = weigh.scoop_g
	assert_between(loaded, weigh.target_g * PowderWeighMinigame.SCOOP_MIN_SHARE, weigh.target_g * PowderWeighMinigame.SCOOP_MAX_SHARE)
	weigh.trickle(5.0)
	assert_almost_eq(weigh.powder_g + weigh.scoop_g, loaded, 0.001, "Pulver geht nicht verloren")
	weigh.add_powder(weigh.target_g)
	assert_true(weigh.is_over_target())
	weigh.empty_scoop()
	var guard: int = 0
	while weigh.is_over_target() and guard < 50:
		weigh.remove_some()
		guard += 1
	assert_almost_eq(weigh.powder_g, weigh.target_g, PowderWeighMinigame.TOLERANCE_G * 2.0)


func test_scoop_animation_loads_powder() -> void:
	var weigh: PowderWeighMinigame = _open_weigh()
	_press(&"interact")
	await wait_seconds(PowderWeighMinigame.MOVE_SECONDS * 2.5)
	assert_eq(weigh.phase, PowderWeighMinigame.Phase.MOVING)
	assert_gt(weigh.scoop_g, 0.0, "Im Eimer gefüllt")
	assert_eq(weigh.powder_g, 0.0, "Unterwegs rieselt nichts")
	_press(&"interact", false)
	await wait_seconds(PowderWeighMinigame.MOVE_SECONDS * 1.5 + 0.3)
	assert_eq(weigh.phase, PowderWeighMinigame.Phase.LOADED)
	assert_gt(weigh.scoop_g, 0.0)


func test_day_end_over_bench_takes_input() -> void:
	var water: PlasterMixMinigame = _open_water()
	_press(&"interact")
	EventBus.modal_ui_changed.emit(true)
	for i: int in 30:
		water._process(FRAME)
	assert_eq(water.water_ml, 0.0, "Hände ruhen unter dem Tagesabschluss")
	_press(&"drop")
	assert_true(minigame_host().is_open())
	EventBus.modal_ui_changed.emit(false)
	_press(&"drop")
	assert_false(minigame_host().is_open())


## Kette aus einem Handgriff am Tisch und einem Kartenspiel.
func test_card_stage_after_bench_shows_window() -> void:
	var chain: MinigameData = MinigameData.new()
	for path: String in ["plaster_mix", "shade_taking"]:
		var stage: MinigameStageData = MinigameStageData.new()
		stage.minigame = load("res://data/minigames/%s.tres" % path)
		chain.stages.append(stage)
	var host: MinigameHost = minigame_host()
	var context: Dictionary = {Minigame.CONTEXT_STATION: station("PlasterStation")}
	EventBus.minigame_requested.emit(chain, context, func(_score: float) -> void: pass)
	host.get_game()._finish(1.0)
	assert_false(host.get_game() is BenchMinigame)
	assert_true((host.get_node("Center") as Control).visible)
	assert_true(station("PlasterStation").bench_tools.visible)
	host._close(MinigameHost.CANCELLED)


func _open_stage(type: Script) -> BenchMinigame:
	_open_water()
	var host: MinigameHost = minigame_host()
	while host.is_open() and host.get_game().get_script() != type:
		host.get_game()._finish(1.0)
	return host.get_game() as BenchMinigame


func _run(bench: BenchMinigame, seconds: float) -> void:
	for i: int in roundi(seconds / FRAME):
		bench._process(FRAME)


func test_mixing_goes_from_powder_to_vacuum() -> void:
	var mixer: VacuumMixMinigame = _open_stage(VacuumMixMinigame) as VacuumMixMinigame
	_press(&"bench_confirm")
	assert_eq(mixer.phase, VacuumMixMinigame.Phase.POWDER, "Ohne Pulver kein Deckel")
	_press(&"interact")
	_run(mixer, 4.5)
	assert_eq(mixer.phase, VacuumMixMinigame.Phase.SPATULA, "Eingestreut und eingesumpft")
	mixer.drag(Vector2(200, 0))
	assert_gt(mixer.strokes, 0.0)
	_run(mixer, 8.0)
	assert_true(mixer.is_wetted())
	_press(&"interact", false)
	_press(&"interact")
	assert_eq(mixer.phase, VacuumMixMinigame.Phase.MIXING)
	await wait_seconds(VacuumMixMinigame.DOCK_SECONDS + 0.3)
	mixer.device_seconds = 38.0
	assert_almost_eq(mixer.get_score(), 1.0, 0.001)
	_press(&"bench_confirm")
	var pour: CastPourMinigame = minigame_host().get_game() as CastPourMinigame
	assert_not_null(pour, "Danach wird ausgegossen")
	assert_lt(pour._working_seconds, CastPourMinigame.WORKING_SECONDS, "Verarbeitungszeit läuft seit dem Rühren")


func test_pouring_with_care_fills_without_bubbles() -> void:
	var pour: CastPourMinigame = _open_stage(CastPourMinigame) as CastPourMinigame
	var guard: int = 0
	while not pour.simulation.is_full() and guard < 60:
		pour.set_holding(true)
		_run(pour, 0.8)
		pour.set_holding(false)
		_run(pour, 0.3)
		if pour._is_refilling:
			await wait_seconds(CastPourMinigame.MOVE_SECONDS * 5.0 + 0.1)
		guard += 1
	assert_true(pour.simulation.is_full())
	assert_almost_eq(pour.simulation.get_score(), 1.0, 0.001)


func test_pouring_too_fast_traps_air() -> void:
	var pour: CastPourMinigame = _open_stage(CastPourMinigame) as CastPourMinigame
	pour.set_holding(true)
	pour.drag(Vector2(0, 400))
	_run(pour, 0.7)
	assert_true(pour.is_too_fast())
	assert_gt(pour.simulation.air[0], 0.0)


func test_confirm_key_switches_vibrator() -> void:
	var pour: CastPourMinigame = _open_stage(CastPourMinigame) as CastPourMinigame
	_press(&"bench_confirm")
	assert_eq(pour.simulation.vibration, PourSimulation.Vibration.STRONG)
	_press(&"bench_confirm")
	assert_eq(pour.simulation.vibration, PourSimulation.Vibration.OFF)
	assert_true(minigame_host().is_open())


func test_plaster_sets_when_time_runs_out() -> void:
	var pour: CastPourMinigame = _open_stage(CastPourMinigame) as CastPourMinigame
	_run(pour, CastPourMinigame.WORKING_SECONDS / CastPourMinigame.WORKING_SPEED + CastPourMinigame.END_SECONDS + 0.5)
	assert_false(minigame_host().is_open(), "Fest gewordener Gips beendet das Ausgießen")


func test_trimming_presses_only_while_held() -> void:
	add_waiting_order("A2", false, null, true)
	take_scan()
	process_held_at(station("DisinfectionStation"))
	process_held_at(station("ModelStation"))
	process_held_at(station("PlasterStation"))
	station("TrimmerStation").interact(player)
	var trim: TrimMinigame = minigame_host().get_game() as TrimMinigame
	var before: float = trim.simulation.excess[0]
	trim.drag(Vector2(100, 0))
	_run(trim, 0.5)
	assert_almost_eq(trim.angle, 100.0 * TrimMinigame.DRAG_TURN, 0.001, "Drehen geht auch ohne Andrücken")
	assert_eq(trim.simulation.excess[0], before)
	trim.angle = 0.0
	_press(&"interact")
	_run(trim, 0.5)
	assert_lt(trim.simulation.excess[0], before, "Angedrückt wird Gips abgetragen")

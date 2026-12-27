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


func test_card_stage_after_bench_shows_window() -> void:
	_open_weigh()._finish(1.0)
	var host: MinigameHost = minigame_host()
	assert_false(host.get_game() is BenchMinigame)
	assert_true((host.get_node("Center") as Control).visible)
	assert_true(station("PlasterStation").bench_tools.visible)

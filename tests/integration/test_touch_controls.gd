extends GameSceneTest
## Touch-Steuerung in der echten Spielszene (simulierte Finger).

var _touch_before: String


func before_each() -> void:
	_touch_before = Settings.touch_controls
	Settings.touch_controls = "on"
	await super.before_each()
	await wait_process_frames(1)


func after_each() -> void:
	touch().call("_release_all")
	Settings.touch_controls = _touch_before
	await super.after_each()


func touch() -> TouchControls:
	return game.get_node("UI/TouchControls") as TouchControls


func finger(index: int, position: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	touch()._input(event)


func swipe(index: int, position: Vector2, relative: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = index
	event.position = position
	event.relative = relative
	touch()._input(event)


func test_visible_while_playing_and_mouse_stays_free() -> void:
	assert_true(touch().visible)
	assert_ne(Input.mouse_mode, Input.MOUSE_MODE_CAPTURED)


func test_joystick_moves_forward() -> void:
	var start: Vector2 = Vector2(150, touch().size.y - 150)
	finger(0, start, true)
	swipe(0, start + Vector2(0, -100), Vector2(0, -100))
	touch()._apply_movement()
	assert_lt(Input.get_vector("move_left", "move_right", "move_forward", "move_back").y, -0.5)
	finger(0, start, false)
	touch()._apply_movement()
	assert_eq(Input.get_vector("move_left", "move_right", "move_forward", "move_back"), Vector2.ZERO)


func test_swipe_on_right_side_turns_player() -> void:
	var before: float = player.rotation.y
	var spot: Vector2 = Vector2(touch().size.x * 0.6, touch().size.y * 0.4)
	finger(1, spot, true)
	swipe(1, spot + Vector2(-80, 0), Vector2(-80, 0))
	finger(1, spot, false)
	assert_gt(player.rotation.y, before, "Nach links wischen dreht nach links")


func test_walk_and_look_at_the_same_time() -> void:
	var stick: Vector2 = Vector2(150, touch().size.y - 150)
	var look: Vector2 = Vector2(touch().size.x * 0.6, touch().size.y * 0.4)
	var before: float = player.rotation.y
	finger(0, stick, true)
	finger(1, look, true)
	swipe(0, stick + Vector2(100, 0), Vector2(100, 0))
	swipe(1, look + Vector2(50, 0), Vector2(50, 0))
	touch()._apply_movement()
	assert_gt(Input.get_vector("move_left", "move_right", "move_forward", "move_back").x, 0.5)
	assert_lt(player.rotation.y, before)
	finger(0, stick, false)
	finger(1, look, false)


## Im Browser liefert Godot bei mehreren Fingern falsche Abstände in `relative`.
func test_wrong_relative_from_browser_does_not_make_camera_jump() -> void:
	var stick: Vector2 = Vector2(150, touch().size.y - 150)
	var look: Vector2 = Vector2(touch().size.x * 0.6, touch().size.y * 0.4)
	finger(0, stick, true)
	finger(1, look, true)
	var before: Vector2 = Vector2(player.rotation.y, player._head.rotation.x)
	for i: int in range(1, 11):
		swipe(0, stick + Vector2(0, -i), stick - look)
		swipe(1, look, look - stick)
	assert_almost_eq(player.rotation.y, before.x, 0.0001, "Blickfinger ruht, also ruht die Kamera")
	assert_almost_eq(player._head.rotation.x, before.y, 0.0001)
	swipe(1, look + Vector2(-20, 0), look - stick)
	var expected: float = 20.0 * player.mouse_sensitivity * Settings.mouse_sensitivity * TouchControls.LOOK_FACTOR
	assert_almost_eq(angle_difference(before.x, player.rotation.y), expected, 0.0001)
	finger(0, stick, false)
	finger(1, look, false)


func test_orders_button_opens_order_list() -> void:
	var panel: Control = game.get_node("UI/OrdersPanel") as Control
	var center: Vector2 = touch()._get_buttons()[&"open_orders"][0]
	finger(2, center, true)
	finger(2, center, false)
	await wait_process_frames(1)
	assert_true(panel.visible)


func test_mouse_clicks_do_not_interact_in_touch_mode() -> void:
	add_waiting_order()
	var intake: Station = station("IntakeStation")
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	player._current_interactable = intake.get_node("Interactable") as Interactable
	player._unhandled_input(click)
	assert_false(intake.processor.jobs.size() > 0, "Ein Tipp ins Bild darf nichts auslösen")


func test_bench_buttons_and_swipe_for_dosing() -> void:
	add_waiting_order("A2", false, null, true)
	take_scan()
	process_held_at(station("DisinfectionStation"))
	process_held_at(station("ModelStation"))
	station("PlasterStation").interact(player)
	var water: PlasterMixMinigame = minigame_host().get_game() as PlasterMixMinigame
	assert_true(touch().is_active(), "Knöpfe bleiben beim Arbeiten sichtbar")
	assert_true(touch()._get_buttons().has(&"bench_confirm"))
	water.set_holding(true)
	var tilt: float = water._tilt_level
	var spot: Vector2 = touch().size * 0.5
	var direction: float = player.rotation.y
	finger(1, spot, true)
	swipe(1, spot + Vector2(0, 60), Vector2(0, 60))
	finger(1, spot, false)
	assert_gt(water._tilt_level, tilt, "Wischen kippt die Kanne stärker")
	assert_eq(player.rotation.y, direction, "Blickrichtung bleibt")
	EventBus.modal_ui_changed.emit(true)
	assert_false(touch().is_active(), "Unter einem Fenster keine Touch-Knöpfe")
	EventBus.modal_ui_changed.emit(false)
	minigame_host()._close(MinigameHost.CANCELLED)
	assert_false(touch()._get_buttons().has(&"bench_confirm"))

extends GameSceneTest
## Geführter erster Tag in der echten Spielszene.


func before_each() -> void:
	SaveManager.save_path = TEST_SAVE_PATH
	SaveManager.delete_save()
	SaveManager.start_new_game(true)
	GameState.minigames_enabled = true
	Settings.language = "de"
	await start_game()


func tutorial() -> TutorialDirector:
	return game.get_node("Tutorial") as TutorialDirector


func test_first_day_has_only_the_calm_tutorial_order() -> void:
	var orders: Array[Order] = OrderManager.get_open_orders()
	assert_eq(orders.size(), 1)
	var order: Order = orders[0]
	assert_eq(order.id, GameState.tutorial_order_id)
	assert_false(order.is_rush)
	assert_false(order.is_analog)
	assert_false(order.needs_shade_taking())
	assert_gt(order.deadline, GameClock.to_absolute_minute(GameState.day, GameClock.DEFAULT_DAY_END_MINUTE))


func test_arrow_follows_the_crown() -> void:
	assert_eq(tutorial().get_target(), station("IntakeStation"))
	take_scan()
	assert_eq(GameState.tutorial_step, 1)
	assert_eq(tutorial().get_target(), station("CadStation"))
	process_held_at(station("CadStation"))
	assert_eq(tutorial().get_target(), station("MillingStation"))


func test_skipping_hides_tutorial() -> void:
	GameState.set_tutorial_step(TutorialProgress.FINISHED)
	assert_null(tutorial().get_current_step())
	assert_null(tutorial().get_target())


func test_tutorial_step_is_saved() -> void:
	take_scan()
	var data: Dictionary = GameState.to_dict()
	GameState.reset()
	assert_false(GameState.is_tutorial_active())
	GameState.from_dict(data)
	assert_eq(GameState.tutorial_step, 1)
	assert_eq(GameState.tutorial_order_id, OrderManager.get_open_orders()[0].id)

extends GameSceneTest
## Minispiele an den Stationen und Fräserverschleiß.

const PLASTER_MIX: MinigameData = preload("res://data/minigames/plaster_mix.tres")
const NESTING: MinigameData = preload("res://data/minigames/crown_nesting.tres")
const SHADE: MinigameData = preload("res://data/minigames/shade_taking.tres")


func _start_plaster() -> Station:
	add_waiting_order("A2", false, null, true)
	take_scan()
	var plaster: Station = station("PlasterStation")
	plaster.interact(player)
	return plaster


func test_plaster_exact_water_keeps_quality() -> void:
	var plaster: Station = _start_plaster()
	var game_node: PlasterMixMinigame = minigame_host().get_game() as PlasterMixMinigame
	assert_not_null(game_node, "Gips-Minispiel ist offen")
	game_node.pour(PlasterMixMinigame.TARGET_ML)
	game_node.mix()
	assert_false(minigame_host().is_open())
	var job: StationJob = plaster.processor.jobs[0]
	assert_eq(job.workpiece.quality, Workpiece.QUALITY_MAX)
	assert_false(job.is_in_manual_phase(), "Minispiel ersetzt die Handarbeit")


func test_plaster_too_much_water_costs_quality() -> void:
	var plaster: Station = _start_plaster()
	var game_node: PlasterMixMinigame = minigame_host().get_game() as PlasterMixMinigame
	game_node.pour(PlasterMixMinigame.MAX_ML)
	game_node.mix()
	assert_eq(plaster.processor.jobs[0].workpiece.quality, Workpiece.QUALITY_MAX - PLASTER_MIX.max_quality_penalty)


func test_cancel_keeps_workpiece_in_hand() -> void:
	add_waiting_order("A2", false, null, true)
	take_scan()
	station("PlasterStation").interact(player)
	minigame_host()._close(MinigameHost.CANCELLED)
	assert_true(player.is_holding(), "Abbrechen: nichts eingelegt")
	assert_eq(station("PlasterStation").processor.jobs.size(), 0)


func test_disabled_minigames_give_average_result_and_need_handwork() -> void:
	GameState.minigames_enabled = false
	var plaster: Station = _start_plaster()
	assert_false(minigame_host().is_open())
	var job: StationJob = plaster.processor.jobs[0]
	assert_eq(job.workpiece.quality, Workpiece.QUALITY_MAX - MinigameRules.get_penalty(PLASTER_MIX.default_score, PLASTER_MIX.max_quality_penalty))
	assert_true(job.is_in_manual_phase(), "Ohne Minispiel wird wie gewohnt gearbeitet")
	GameState.minigames_enabled = true


func test_nesting_overlap_ruins_quality() -> void:
	add_waiting_order("A2")
	take_scan()
	process_held_at(station("CadStation"))
	var mill: Station = station("MillingStation")
	mill.interact(player)
	(game.get_node("UI/MaterialMenu") as MaterialMenu)._choose(material_for("A2"))
	var nesting: CrownNestingMinigame = minigame_host().get_game() as CrownNestingMinigame
	assert_not_null(nesting, "Platzieren-Minispiel ist offen")
	nesting.place_at(Vector2(CrownNestingMinigame.DISC_RADIUS, 0.0))
	assert_eq(mill.processor.jobs[0].workpiece.quality, Workpiece.QUALITY_MAX - NESTING.max_quality_penalty)


func test_nesting_clearance_detects_used_spots() -> void:
	var nesting: CrownNestingMinigame = CrownNestingMinigame.new()
	nesting.used_spots = [Vector3(0.0, 0.0, 20.0)]
	assert_lt(nesting.get_clearance(Vector2(10.0, 0.0)), 0.0, "Trifft gefräste Stelle")
	assert_gt(nesting.get_clearance(Vector2(-80.0, 0.0)), CrownNestingMinigame.SAFE_MARGIN)
	nesting.free()


func test_shade_taking_wrong_neighbour() -> void:
	var order: Order = add_waiting_order("A3")
	order.shade_in_lab = true
	assert_string_contains(OrderText.describe_work(order), tr("ORDER_SHADE_IN_LAB"))
	station("IntakeStation").interact(player)
	var shade_game: ShadeTakingMinigame = minigame_host().get_game() as ShadeTakingMinigame
	assert_not_null(shade_game, "Farbnahme-Minispiel ist offen")
	shade_game.choose("A2")
	assert_true(order.shade_taken)
	assert_eq(order.shade, "A2", "Gefertigt wird, was bestimmt wurde")
	var job: StationJob = station("IntakeStation").processor.jobs[0]
	assert_eq(job.workpiece.quality, Workpiece.QUALITY_MAX - roundi(SHADE.max_quality_penalty * 0.5))


func test_staff_take_shade_correctly() -> void:
	var order: Order = add_waiting_order("A3")
	order.shade_in_lab = true
	assert_true((station("IntakeStation") as IntakeStation).accept_order(false))
	assert_false(minigame_host().is_open())
	assert_true(order.shade_taken)
	assert_eq(order.shade, "A3")


func test_dull_tool_costs_quality_and_can_be_changed() -> void:
	var mill: MillingStation = station("MillingStation") as MillingStation
	mill.tool_wear = 0.9
	add_waiting_order("A2")
	take_scan()
	process_held_at(station("CadStation"))
	mill.interact(player)
	(game.get_node("UI/MaterialMenu") as MaterialMenu)._choose(material_for("A2"))
	finish_minigame()
	EventBus.time_advanced.emit(mill.processor.jobs[0].step.get_total_minutes())
	var data: StationData = mill.processor.data
	var expected_penalty: int = MinigameRules.get_tool_wear_penalty(0.9, data.tool_wear_max_penalty)
	assert_gt(expected_penalty, 0)
	assert_eq(mill.processor.jobs[0].workpiece.quality, Workpiece.QUALITY_MAX - expected_penalty)
	assert_almost_eq(mill.tool_wear, 0.9 + data.tool_wear_per_job, 0.001)
	mill.interact(player)
	assert_true(player.is_holding(), "Fertige Krone entnommen")
	var money_before: int = GameState.money
	player.drop_held()
	mill.interact(player)
	assert_eq(mill.tool_wear, 0.0, "Neuer Fräser")
	assert_eq(money_before - GameState.money, data.tool_cost)


func test_worn_out_tool_breaks_after_job() -> void:
	var mill: MillingStation = station("MillingStation") as MillingStation
	mill.tool_wear = MinigameRules.TOOL_WEAR_MAX - 0.01
	add_waiting_order("A2")
	take_scan()
	process_held_at(station("CadStation"))
	mill.interact(player)
	(game.get_node("UI/MaterialMenu") as MaterialMenu)._choose(material_for("A2"))
	finish_minigame()
	var tools_before: int = GameState.day_stats.tool_costs
	EventBus.time_advanced.emit(mill.processor.jobs[0].step.get_total_minutes())
	assert_eq(mill.tool_wear, 0.0)
	assert_eq(GameState.day_stats.tool_costs - tools_before, mill.processor.data.tool_cost)

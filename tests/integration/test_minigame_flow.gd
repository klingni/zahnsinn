extends GameSceneTest
## Minispiele an den Stationen und Fräserverschleiß.

const PIN_CHAIN: MinigameData = preload("res://data/minigames/pin_crown.tres")
const PLASTER_CHAIN: MinigameData = preload("res://data/minigames/plaster_crown.tres")
const HARD_STONE: GypsumData = preload("res://data/materials/hard_stone.tres")
const DIE_STONE: GypsumData = preload("res://data/materials/die_stone.tres")
const NESTING: MinigameData = preload("res://data/minigames/crown_nesting.tres")
const SHADE: MinigameData = preload("res://data/minigames/shade_taking.tres")


## Analoger Auftrag, desinfiziert, Gips-Kette am Gipsplatz geöffnet.
func _start_plaster() -> Station:
	add_waiting_order("A2", false, null, true)
	take_scan()
	process_held_at(station("DisinfectionStation"))
	process_held_at(station("ModelStation"))
	var plaster: Station = station("PlasterStation")
	plaster.interact(player)
	return plaster


func test_plaster_chain_perfect_keeps_quality() -> void:
	var plaster: Station = _start_plaster()
	assert_eq(minigame_host().get_stage_index(), 0)
	finish_minigame(1.0)
	assert_false(minigame_host().is_open())
	var job: StationJob = plaster.processor.jobs[0]
	assert_eq(job.workpiece.quality, Workpiece.QUALITY_MAX)
	assert_false(job.is_in_manual_phase(), "Minispiele ersetzen die Handarbeit")


func test_plaster_chain_uses_right_gypsum_per_stage() -> void:
	_start_plaster()
	var water: PlasterMixMinigame = minigame_host().get_game() as PlasterMixMinigame
	assert_not_null(water, "Erst das Wasser für den Gegenkiefer")
	assert_almost_eq(water.target_ml, HARD_STONE.water_ml_per_100g, 0.01, "Hartgips: 30 ml auf 100 g")
	water.pour(water.target_ml)
	water.mix()
	var die_water: PlasterMixMinigame = minigame_host().get_game() as PlasterMixMinigame
	assert_almost_eq(die_water.target_ml, DIE_STONE.water_ml_per_100g, 0.01, "Superhartgips: 21 ml")
	die_water.pour(die_water.target_ml)
	die_water.mix()
	var weigh: PowderWeighMinigame = minigame_host().get_game() as PowderWeighMinigame
	assert_not_null(weigh, "Erst das Wasser, dann das Pulver")
	assert_eq(weigh.get_gypsum(), DIE_STONE)


func test_plaster_too_much_water_costs_quality() -> void:
	var plaster: Station = _start_plaster()
	var water: PlasterMixMinigame = minigame_host().get_game() as PlasterMixMinigame
	water.pour(water.max_ml)
	water.mix()
	finish_minigame(1.0)
	var expected: int = MinigameRules.get_penalty(MinigameData.combine_scores([0.0, 1.0, 1.0, 1.0, 1.0]), PLASTER_CHAIN.max_quality_penalty)
	assert_gt(expected, 0)
	assert_eq(plaster.processor.jobs[0].workpiece.quality, Workpiece.QUALITY_MAX - expected)


func test_bubble_in_die_means_pouring_again() -> void:
	var plaster: Station = _start_plaster()
	var host: MinigameHost = minigame_host()
	while host.is_open() and not host.get_game() is CastPourMinigame:
		host.get_game()._finish(1.0)
	var pour: CastPourMinigame = host.get_game() as CastPourMinigame
	assert_not_null(pour, "Zum Schluss wird ausgegossen")
	pour.set_vibration(PourSimulation.Vibration.OFF)
	var guard: int = 0
	while not pour.simulation.is_full() and guard < 1000:
		pour.simulation.pour(5.0, 0.1)
		guard += 1
	assert_true(pour.simulation.has_die_bubble())
	var money_before: int = GameState.money
	pour.finish_pour()
	assert_false(host.is_open())
	assert_true(player.is_holding(), "Abdruck bleibt in der Hand")
	assert_eq(player.held.state, Workpiece.State.PINNED)
	assert_eq(plaster.processor.jobs.size(), 0)
	assert_eq(money_before - GameState.money, DIE_STONE.cost_per_unit + HARD_STONE.cost_per_unit, "Gips ist verbraucht")


func test_cancel_keeps_workpiece_in_hand() -> void:
	var plaster: Station = _start_plaster()
	minigame_host()._close(MinigameHost.CANCELLED)
	assert_true(player.is_holding(), "Abbrechen: nichts eingelegt")
	assert_eq(plaster.processor.jobs.size(), 0)


func test_disabled_minigames_give_average_result_and_need_handwork() -> void:
	GameState.minigames_enabled = false
	var plaster: Station = _start_plaster()
	assert_false(minigame_host().is_open())
	var job: StationJob = plaster.processor.jobs[0]
	var expected: int = 0
	for chain: MinigameData in [PIN_CHAIN, PLASTER_CHAIN]:
		expected += MinigameRules.get_penalty(chain.default_score, chain.max_quality_penalty)
	assert_eq(job.workpiece.quality, Workpiece.QUALITY_MAX - expected, "Pinnen und Ausgießen mit mittlerem Ergebnis")
	assert_true(job.is_in_manual_phase(), "Ohne Minispiel wird wie gewohnt gearbeitet")
	GameState.minigames_enabled = true


func test_trimmer_chain_trims_both_models() -> void:
	add_waiting_order("A2", false, null, true)
	take_scan()
	process_held_at(station("DisinfectionStation"))
	process_held_at(station("ModelStation"))
	process_held_at(station("PlasterStation"))
	var trimmer: Station = station("TrimmerStation")
	trimmer.interact(player)
	var trim: TrimMinigame = minigame_host().get_game() as TrimMinigame
	assert_not_null(trim, "Trimm-Minispiel ist offen")
	trim.done()
	assert_eq(minigame_host().get_stage_index(), 1, "Danach der Gegenkiefer")
	finish_minigame(1.0)
	assert_eq(trimmer.processor.jobs.size(), 1)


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

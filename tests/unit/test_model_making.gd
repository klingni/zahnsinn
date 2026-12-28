extends GutTest
## Modellherstellung: Ausgießen, Trimmen, Minispiel-Ketten, Gipsarten.

const DIE_STONE: GypsumData = preload("res://data/materials/die_stone.tres")
const HARD_STONE: GypsumData = preload("res://data/materials/hard_stone.tres")
const CROWN: OrderTypeData = preload("res://data/order_types/zirconia_crown.tres")


func test_gypsum_ratios() -> void:
	assert_between(DIE_STONE.water_ml_per_100g, 20.0, 22.0, "Superhartgips 20–22 ml/100 g")
	assert_eq(HARD_STONE.water_ml_per_100g, 30.0, "Hartgips 30 ml/100 g")


func test_slow_pouring_fills_without_bubbles() -> void:
	var sim: PourSimulation = PourSimulation.new(5, 2)
	sim.vibration = PourSimulation.Vibration.MEDIUM
	var guard: int = 0
	while not sim.is_full() and guard < 1000:
		sim.pour(0.5, 0.1)
		guard += 1
	assert_true(sim.is_full())
	assert_false(sim.has_die_bubble())
	assert_eq(sim.get_score(), 1.0)


func test_pouring_without_vibration_traps_air() -> void:
	var sim: PourSimulation = PourSimulation.new(5, 0)
	sim.vibration = PourSimulation.Vibration.OFF
	for i: int in 10:
		sim.pour(1.0, 0.1)
	assert_true(sim.has_die_bubble(), "Zu schnell ohne Rütteln: Blase im Stumpf")
	assert_eq(sim.get_score(), 0.0)


func test_strong_vibration_separates_stone() -> void:
	var sim: PourSimulation = PourSimulation.new(2)
	sim.vibration = PourSimulation.Vibration.STRONG
	while not sim.is_full():
		sim.pour(1.0, 0.1)
	assert_almost_eq(sim.get_score(), 1.0 - PourSimulation.SEPARATION_PENALTY[PourSimulation.Vibration.STRONG], 0.001)


func test_situation_model_bubble_costs_points_but_no_failure() -> void:
	var sim: PourSimulation = PourSimulation.new(5)
	sim.vibration = PourSimulation.Vibration.OFF
	sim.pour(5.0, 0.1)
	assert_false(sim.has_die_bubble(), "Ohne Stumpf kein Fehlguss")
	assert_true(sim.bubbles[0])


func _flat_excess(value: float) -> Array[float]:
	var values: Array[float] = []
	for i: int in TrimSimulation.SEGMENTS:
		values.append(value)
	return values


func test_trim_exactly_to_line_scores_full() -> void:
	var sim: TrimSimulation = TrimSimulation.new(_flat_excess(0.0))
	assert_eq(sim.get_score(), 1.0)


func test_trim_leftover_excess_costs_points() -> void:
	var sim: TrimSimulation = TrimSimulation.new(_flat_excess(TrimSimulation.EXCESS_ZERO))
	assert_eq(sim.get_score(), 0.0)


func test_grinding_too_long_damages_model() -> void:
	var sim: TrimSimulation = TrimSimulation.new(_flat_excess(1.0))
	for i: int in 50:
		sim.grind(0.0, 0.1)
	assert_true(sim.damaged[0], "In die Zähne geschliffen")
	assert_eq(sim.get_segment_score(0), 0.0)
	assert_false(sim.damaged[TrimSimulation.SEGMENTS / 2], "Gegenüber nichts passiert")


func test_trim_segment_wraps_around() -> void:
	assert_eq(TrimSimulation.segment_at(TAU), 0)
	assert_eq(TrimSimulation.segment_at(-TAU / TrimSimulation.SEGMENTS), TrimSimulation.SEGMENTS - 1)


func test_chain_score_is_average() -> void:
	assert_almost_eq(MinigameData.combine_scores([1.0, 0.5, 0.0]), 0.5, 0.001)
	assert_eq(MinigameData.combine_scores([]), 0.0)


func test_analog_crown_route_order() -> void:
	var states: Array[Workpiece.State] = []
	for step: StationData in CROWN.get_route(true):
		states.append(step.output_state)
	assert_eq(states.slice(0, 7), [
		Workpiece.State.IMPRESSION, Workpiece.State.DISINFECTED, Workpiece.State.PINNED, Workpiece.State.CAST,
		Workpiece.State.TRIMMED, Workpiece.State.DIE_MODEL, Workpiece.State.SCAN,
	] as Array[Workpiece.State])


func test_weigh_minigame_scores_target() -> void:
	var weigh: PowderWeighMinigame = preload("res://scenes/minigames/powder_weigh_minigame.tscn").instantiate()
	add_child_autofree(weigh)
	weigh.begin({Minigame.CONTEXT_GYPSUM: HARD_STONE, Minigame.CONTEXT_POWDER_G: 150.0})
	watch_signals(weigh)
	weigh.add_powder(150.5)
	weigh.done()
	assert_signal_emitted_with_parameters(weigh, "finished", [1.0])


func test_vacuum_minigame_needs_spatula_and_timing() -> void:
	var mixer: VacuumMixMinigame = preload("res://scenes/minigames/vacuum_mix_minigame.tscn").instantiate()
	add_child_autofree(mixer)
	mixer.begin({Minigame.CONTEXT_GYPSUM: DIE_STONE})
	for i: int in VacuumMixMinigame.SPATULA_STROKES:
		mixer.spatula_stroke()
	mixer.toggle_mixing()
	mixer.device_seconds = 38.0
	assert_eq(mixer.get_score(), 1.0)
	mixer.strokes = 0
	assert_almost_eq(mixer.get_score(), VacuumMixMinigame.DRY_MIN_FACTOR, 0.001, "Klumpen ohne Vorspateln")

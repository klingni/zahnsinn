extends GutTest
## Preis-, Qualitäts-, Ruf- und Aufkommensberechnung.

const CROWN: OrderTypeData = preload("res://data/order_types/zirconia_crown.tres")
const BOHRMANN: PracticeData = preload("res://data/practices/bohrmann.tres")
const STRAHLEMANN: PracticeData = preload("res://data/practices/strahlemann.tres")
const A2: MaterialData = preload("res://data/materials/zirconia_a2_18.tres")
const A3: MaterialData = preload("res://data/materials/zirconia_a3_14.tres")


func test_matching_shade_has_no_penalty() -> void:
	assert_eq(OrderRules.get_material_penalty("A2", A2), 0)


func test_wrong_shade_has_penalty() -> void:
	assert_eq(OrderRules.get_material_penalty("A2", A3), OrderRules.SHADE_MISMATCH_PENALTY)


func test_missing_material_has_penalty() -> void:
	assert_eq(OrderRules.get_material_penalty("A2", null), OrderRules.SHADE_MISMATCH_PENALTY)


func test_payment_is_base_price_for_normal_practice() -> void:
	assert_eq(OrderRules.calculate_payment(CROWN, BOHRMANN, false, false), CROWN.base_price)


func test_premium_practice_pays_more() -> void:
	assert_eq(
		OrderRules.calculate_payment(CROWN, STRAHLEMANN, false, false),
		roundi(CROWN.base_price * STRAHLEMANN.price_factor)
	)
	assert_gt(STRAHLEMANN.price_factor, 1.0)


func test_rush_surcharge() -> void:
	var expected: int = roundi(CROWN.base_price * (1.0 + CROWN.rush_surcharge_percent / 100.0))
	assert_eq(OrderRules.calculate_payment(CROWN, BOHRMANN, true, false), expected)


func test_remake_is_free() -> void:
	assert_eq(OrderRules.calculate_payment(CROWN, STRAHLEMANN, true, true), 0)


func test_reputation_excellent() -> void:
	assert_eq(OrderRules.calculate_reputation_delta(100), OrderRules.REPUTATION_EXCELLENT)


func test_reputation_acceptable() -> void:
	assert_eq(
		OrderRules.calculate_reputation_delta(OrderRules.QUALITY_ACCEPTABLE),
		OrderRules.REPUTATION_ACCEPTABLE
	)


func test_reputation_poor_quality() -> void:
	assert_eq(OrderRules.calculate_reputation_delta(60), OrderRules.REPUTATION_POOR)


func test_wrong_shade_leads_to_remake() -> void:
	var w: Workpiece = Workpiece.new(1, CROWN)
	w.reduce_quality(OrderRules.get_material_penalty("A2", A3))
	assert_true(OrderRules.needs_remake(w.quality))
	assert_lt(OrderRules.calculate_reputation_delta(w.quality), 0)


func test_good_quality_needs_no_remake() -> void:
	assert_false(OrderRules.needs_remake(Workpiece.QUALITY_MAX))
	assert_false(OrderRules.needs_remake(OrderRules.QUALITY_ACCEPTABLE))


func test_reputation_is_clamped() -> void:
	assert_eq(OrderRules.clamp_reputation(150), OrderRules.REPUTATION_MAX)
	assert_eq(OrderRules.clamp_reputation(-5), OrderRules.REPUTATION_MIN)


func test_order_count_grows_with_reputation() -> void:
	assert_eq(OrderRules.get_order_count_range(0), Vector2i(1, 1))
	assert_eq(OrderRules.get_order_count_range(50), Vector2i(1, 2))
	assert_eq(OrderRules.get_order_count_range(60), Vector2i(2, 3))
	assert_eq(OrderRules.get_order_count_range(100), Vector2i(3, 4))


func test_rush_chance_grows_with_reputation() -> void:
	assert_almost_eq(OrderRules.get_rush_chance(0), OrderRules.RUSH_CHANCE_AT_ZERO, 0.001)
	assert_almost_eq(OrderRules.get_rush_chance(100), OrderRules.RUSH_CHANCE_AT_MAX, 0.001)
	assert_gt(OrderRules.get_rush_chance(80), OrderRules.get_rush_chance(20))


func test_order_lateness() -> void:
	var order: Order = Order.new()
	order.deadline = GameClock.to_absolute_minute(1, 14 * 60)
	assert_false(order.is_late_at(GameClock.to_absolute_minute(1, 14 * 60)))
	assert_true(order.is_late_at(GameClock.to_absolute_minute(1, 14 * 60 + 1)))
	assert_true(order.is_late_at(GameClock.to_absolute_minute(2, 8 * 60)))


func test_day_stats_profit_includes_running_costs() -> void:
	var stats: DayStats = DayStats.new(1, 50)
	stats.revenue = 360
	stats.material_costs = 40
	stats.rent = 150
	stats.electricity_costs = 7.6
	stats.reputation_end = 53
	assert_eq(stats.get_electricity_costs(), 8)
	assert_eq(stats.get_total_costs(), 198)
	assert_eq(stats.get_profit(), 162)
	assert_eq(stats.get_reputation_delta(), 3)


func test_impression_adds_model_surcharge() -> void:
	assert_eq(
		OrderRules.calculate_payment(CROWN, BOHRMANN, false, false, true),
		CROWN.base_price + CROWN.analog_surcharge
	)
	assert_gt(CROWN.analog_surcharge, 0)

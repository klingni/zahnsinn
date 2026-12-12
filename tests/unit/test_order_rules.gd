extends GutTest
## Preis-, Qualitäts- und Rufberechnung.

const CROWN: OrderTypeData = preload("res://data/order_types/zirconia_crown.tres")
const A2: MaterialData = preload("res://data/materials/zirconia_a2_18.tres")
const A3: MaterialData = preload("res://data/materials/zirconia_a3_14.tres")


func test_matching_shade_has_no_penalty() -> void:
	assert_eq(OrderRules.get_material_penalty("A2", A2), 0)


func test_wrong_shade_has_penalty() -> void:
	assert_eq(OrderRules.get_material_penalty("A2", A3), OrderRules.SHADE_MISMATCH_PENALTY)


func test_missing_material_has_penalty() -> void:
	assert_eq(OrderRules.get_material_penalty("A2", null), OrderRules.SHADE_MISMATCH_PENALTY)


func test_payment_is_base_price() -> void:
	assert_eq(OrderRules.calculate_payment(CROWN, 100, false), CROWN.base_price)
	assert_eq(OrderRules.calculate_payment(CROWN, 40, true), CROWN.base_price)


func test_reputation_excellent_on_time() -> void:
	assert_eq(OrderRules.calculate_reputation_delta(100, false), OrderRules.REPUTATION_EXCELLENT)


func test_reputation_acceptable() -> void:
	assert_eq(
		OrderRules.calculate_reputation_delta(OrderRules.QUALITY_ACCEPTABLE, false),
		OrderRules.REPUTATION_ACCEPTABLE
	)


func test_reputation_poor_quality() -> void:
	assert_eq(OrderRules.calculate_reputation_delta(60, false), OrderRules.REPUTATION_POOR)


func test_reputation_late_delivery_adds_malus() -> void:
	assert_eq(
		OrderRules.calculate_reputation_delta(100, true),
		OrderRules.REPUTATION_EXCELLENT + OrderRules.REPUTATION_LATE
	)


func test_wrong_shade_crown_costs_reputation() -> void:
	var w: Workpiece = Workpiece.new(1, CROWN)
	w.reduce_quality(OrderRules.get_material_penalty("A2", A3))
	assert_lt(OrderRules.calculate_reputation_delta(w.quality, false), 0)


func test_reputation_is_clamped() -> void:
	assert_eq(OrderRules.clamp_reputation(150), OrderRules.REPUTATION_MAX)
	assert_eq(OrderRules.clamp_reputation(-5), OrderRules.REPUTATION_MIN)


func test_order_lateness() -> void:
	var order: Order = Order.new()
	order.deadline = GameClock.to_absolute_minute(1, 14 * 60)
	assert_false(order.is_late_at(GameClock.to_absolute_minute(1, 14 * 60)))
	assert_true(order.is_late_at(GameClock.to_absolute_minute(1, 14 * 60 + 1)))
	assert_true(order.is_late_at(GameClock.to_absolute_minute(2, 8 * 60)))


func test_day_stats_profit_and_reputation() -> void:
	var stats: DayStats = DayStats.new(1, 50)
	stats.revenue = 360
	stats.material_costs = 40
	stats.reputation_end = 53
	assert_eq(stats.get_profit(), 320)
	assert_eq(stats.get_reputation_delta(), 3)

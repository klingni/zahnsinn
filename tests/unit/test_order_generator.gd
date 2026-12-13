extends GutTest
## Auftragsplanung: Anzahl, Eilaufträge, Praxen, Farben, Neuanfertigungen.

const CONTENT: ContentData = preload("res://data/content.tres")
const DAY: int = 3

var generator: OrderGenerator


func before_each() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 12345
	generator = OrderGenerator.new(CONTENT, rng)


func test_order_count_matches_reputation_range() -> void:
	for reputation: int in [0, 50, 70, 100]:
		var count_range: Vector2i = OrderRules.get_order_count_range(reputation)
		for i: int in 20:
			var count: int = generator.generate_day(DAY, reputation).size()
			assert_between(count, count_range.x, count_range.y)


func test_normal_order_arrives_in_the_morning_and_is_due_next_day() -> void:
	var order: Order = generator.create_order(DAY, 50, false)
	assert_eq(order.status, Order.Status.SCHEDULED)
	assert_eq(order.arrival, GameClock.to_absolute_minute(DAY, OrderGenerator.NORMAL_ARRIVAL_MINUTE))
	assert_gt(order.deadline, GameClock.to_absolute_minute(DAY + 1, 0))
	assert_lt(order.deadline, GameClock.to_absolute_minute(DAY + 2, 0))


func test_rush_order_arrives_before_noon_and_is_due_same_day() -> void:
	for i: int in 20:
		var order: Order = generator.create_order(DAY, 50, true)
		assert_true(order.is_rush)
		assert_between(
			order.arrival,
			GameClock.to_absolute_minute(DAY, OrderGenerator.RUSH_ARRIVAL_EARLIEST),
			GameClock.to_absolute_minute(DAY, OrderGenerator.RUSH_ARRIVAL_LATEST)
		)
		assert_eq(order.deadline, GameClock.to_absolute_minute(DAY, OrderGenerator.RUSH_DEADLINE_MINUTE))


func test_premium_practice_needs_reputation() -> void:
	for i: int in 50:
		var practice: PracticeData = generator.pick_practice(0)
		assert_eq(practice.min_reputation, 0, "Bei Ruf 0 keine Premium-Praxis")


func test_premium_practice_appears_with_high_reputation() -> void:
	var seen_premium: bool = false
	for i: int in 200:
		if generator.pick_practice(100).min_reputation > 0:
			seen_premium = true
	assert_true(seen_premium)


func test_shades_follow_weights() -> void:
	var weights: Dictionary[String, int] = CONTENT.order_types[0].shade_weights
	var counts: Dictionary = {}
	for i: int in 2000:
		var shade: String = generator.pick_shade(CONTENT.order_types[0])
		assert_true(weights.has(shade))
		counts[shade] = int(counts.get(shade, 0)) + 1
	assert_gt(int(counts["A2"]), int(counts["B2"]), "A2 ist häufiger als B2")


func test_every_weighted_shade_has_a_blank() -> void:
	var shades: PackedStringArray = CONTENT.get_available_shades()
	for shade: String in CONTENT.order_types[0].shade_weights.keys():
		assert_true(shades.has(shade), "Für %s fehlt ein Rohling" % shade)


func test_remake_copies_order_and_is_due_next_day() -> void:
	var original: Order = generator.create_order(DAY, 50, true)
	var remake: Order = generator.create_remake(original, DAY + 1, 7 * 60)
	assert_true(remake.is_remake)
	assert_false(remake.is_rush)
	assert_eq(remake.practice, original.practice)
	assert_eq(remake.tooth, original.tooth)
	assert_eq(remake.shade, original.shade)
	assert_eq(
		remake.deadline,
		GameClock.to_absolute_minute(DAY + 2, OrderGenerator.REMAKE_DEADLINE_MINUTE)
	)


func test_splint_orders_need_printer() -> void:
	var printer: UpgradeData = CONTENT.find_upgrade(&"printer")
	for i: int in 50:
		assert_false(generator.pick_order_type([]).required_upgrade != null, "Ohne Drucker keine Schienen")
	var seen_splint: bool = false
	for i: int in 200:
		if generator.pick_order_type([printer.id]).id == &"splint":
			seen_splint = true
	assert_true(seen_splint, "Mit Drucker kommen auch Schienen")


func test_splint_has_jaw_and_no_shade() -> void:
	var splint: OrderTypeData = CONTENT.find_order_type(&"splint")
	for i: int in 20:
		var order: Order = generator.create_order(DAY, 50, false, splint)
		assert_eq(order.shade, "")
		assert_true(order.tooth == OrderText.FDI_UPPER_JAW or order.tooth == OrderText.FDI_LOWER_JAW)


func test_analog_share_depends_on_practice() -> void:
	var crown: OrderTypeData = CONTENT.order_types[0]
	var analog_practice: PracticeData = CONTENT.find_practice(&"bohrmann")
	var digital_practice: PracticeData = CONTENT.find_practice(&"lueckenlos")
	assert_eq(digital_practice.analog_share, 0.0, "Dentalzentrum Lückenlos scannt immer")
	var analog_count: int = 0
	for i: int in 200:
		var order: Order = generator.create_order(DAY, 100, false, crown)
		if order.is_analog:
			analog_count += 1
			assert_gt(order.practice.analog_share, 0.0)
	assert_gt(analog_count, 0)
	assert_gt(analog_practice.analog_share, 0.0)


func test_remake_of_impression_goes_digital() -> void:
	var original: Order = generator.create_order(DAY, 50, false)
	original.is_analog = true
	assert_false(generator.create_remake(original, DAY + 1, 7 * 60).is_analog)

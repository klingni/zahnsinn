extends GutTest
## Tageszeit-Logik.

var clock: GameClock


func before_each() -> void:
	clock = GameClock.new()


func test_day_starts_at_seven() -> void:
	clock.start_day()
	assert_eq(clock.get_minute_of_day(), 7 * 60)
	assert_true(clock.running)


func test_default_scale_one_second_is_one_minute() -> void:
	clock.start_day()
	var minutes: float = clock.advance(10.0)
	assert_almost_eq(minutes, 10.0, 0.001)
	assert_eq(clock.get_minute_of_day(), 7 * 60 + 10)


func test_time_scale() -> void:
	clock.minutes_per_real_second = 5.0
	clock.start_day()
	clock.advance(2.0)
	assert_eq(clock.get_minute_of_day(), 7 * 60 + 10)


func test_clock_does_not_run_before_start() -> void:
	assert_eq(clock.advance(5.0), 0.0)


func test_day_ends_at_sixteen_and_clock_stops() -> void:
	clock.start_day()
	var minutes: float = clock.advance(10000.0)
	assert_almost_eq(minutes, 9.0 * 60.0, 0.001, "Nur bis 16:00 vergeht Zeit")
	assert_true(clock.is_day_over())
	assert_false(clock.running)
	assert_eq(clock.get_minute_of_day(), 16 * 60)
	assert_eq(clock.advance(1.0), 0.0)


func test_day_progress() -> void:
	clock.start_day()
	assert_almost_eq(clock.get_day_progress(), 0.0, 0.001)
	clock.advance(270.0)
	assert_almost_eq(clock.get_day_progress(), 0.5, 0.001)


func test_format_minute() -> void:
	assert_eq(GameClock.format_minute(7 * 60), "07:00")
	assert_eq(GameClock.format_minute(15 * 60 + 5), "15:05")


func test_absolute_minute() -> void:
	assert_eq(GameClock.to_absolute_minute(1, 0), 0)
	assert_eq(GameClock.to_absolute_minute(2, 60), GameClock.MINUTES_PER_DAY + 60)

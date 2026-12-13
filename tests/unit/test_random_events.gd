extends GutTest
## Planung der Zufallsereignisse.

const CONTENT: ContentData = preload("res://data/content.tres")
const POWER: RandomEventData = preload("res://data/events/power_outage.tres")
const DELAY: RandomEventData = preload("res://data/events/material_delay.tres")

var rng: RandomNumberGenerator


func before_each() -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = 4711


func test_at_most_one_event_and_roughly_daily_chance() -> void:
	var planner: RandomEventPlanner = RandomEventPlanner.new(CONTENT.random_events, CONTENT.daily_event_chance, rng)
	var days_with_event: int = 0
	var runs: int = 1000
	for i: int in runs:
		if planner.plan_day(5) != null:
			days_with_event += 1
	var share: float = float(days_with_event) / runs
	assert_almost_eq(share, CONTENT.daily_event_chance, 0.06)


func test_no_events_on_first_day() -> void:
	var planner: RandomEventPlanner = RandomEventPlanner.new(CONTENT.random_events, 1.0, rng)
	for i: int in 50:
		assert_null(planner.plan_day(1), "Am ersten Tag soll man in Ruhe ankommen")


func test_start_within_window_and_duration() -> void:
	var planner: RandomEventPlanner = RandomEventPlanner.new([POWER], 1.0, rng)
	for i: int in 100:
		var plan: RandomEventPlan = planner.plan_day(3)
		assert_between(plan.start_minute, POWER.earliest_start, POWER.latest_start)
		assert_between(plan.end_minute - plan.start_minute, POWER.min_duration, POWER.max_duration)


func test_fixed_end_minute() -> void:
	var planner: RandomEventPlanner = RandomEventPlanner.new([DELAY], 1.0, rng)
	var plan: RandomEventPlan = planner.plan_day(3)
	assert_eq(plan.end_minute, DELAY.end_minute, "Nachlieferung kommt mittags")


func test_plan_due_and_over() -> void:
	var plan: RandomEventPlan = RandomEventPlan.new(POWER, 600, 630)
	assert_false(plan.is_due(599))
	assert_true(plan.is_due(600))
	plan.started = true
	assert_false(plan.is_over(629))
	assert_true(plan.is_over(630))

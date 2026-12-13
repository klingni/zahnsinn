class_name RandomEventPlanner
extends RefCounted
## Würfelt aus, ob und welches Zufallsereignis heute passiert – ohne Szene testbar.
## Höchstens ein Ereignis pro Tag.

## Startzeiten werden auf diese Minutenzahl gerundet.
const START_STEP: int = 5

var rng: RandomNumberGenerator
var events: Array[RandomEventData] = []
## Wahrscheinlichkeit, dass an einem Tag überhaupt etwas passiert.
var daily_chance: float = 0.0


func _init(p_events: Array[RandomEventData], p_daily_chance: float, p_rng: RandomNumberGenerator) -> void:
	events = p_events
	daily_chance = p_daily_chance
	rng = p_rng


## Ereignis für den Tag oder null.
func plan_day(day: int) -> RandomEventPlan:
	if rng.randf() >= daily_chance:
		return null
	var event: RandomEventData = pick_event(day)
	if event == null:
		return null
	return create_plan(event)


func pick_event(day: int) -> RandomEventData:
	var eligible: Array[RandomEventData] = []
	var total: int = 0
	for event: RandomEventData in events:
		if day >= event.min_day and event.weight > 0:
			eligible.append(event)
			total += event.weight
	if eligible.is_empty():
		return null
	var roll: int = rng.randi_range(1, total)
	for event: RandomEventData in eligible:
		roll -= event.weight
		if roll <= 0:
			return event
	return eligible[0]


func create_plan(event: RandomEventData) -> RandomEventPlan:
	@warning_ignore("integer_division")
	var steps: int = maxi(0, (event.latest_start - event.earliest_start) / START_STEP)
	var start: int = event.earliest_start + rng.randi_range(0, steps) * START_STEP
	var end: int
	if event.end_minute > 0:
		end = maxi(start, event.end_minute)
	else:
		end = start + rng.randi_range(event.min_duration, maxi(event.min_duration, event.max_duration))
	return RandomEventPlan.new(event, start, end)

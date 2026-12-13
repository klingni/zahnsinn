class_name RandomEventPlan
extends RefCounted
## Ein für heute geplantes Zufallsereignis mit Beginn und Ende.

var event: RandomEventData
## Beginn und Ende als Minute des Tages.
var start_minute: int = 0
var end_minute: int = 0
var started: bool = false
var finished: bool = false
## Art-spezifische Angabe, z. B. die betroffene Zahnfarbe oder Praxis-ID.
var detail: String = ""


func _init(p_event: RandomEventData = null, p_start: int = 0, p_end: int = 0) -> void:
	event = p_event
	start_minute = p_start
	end_minute = p_end


func is_due(minute_of_day: int) -> bool:
	return not started and minute_of_day >= start_minute


func is_over(minute_of_day: int) -> bool:
	return started and not finished and minute_of_day >= end_minute


func to_dict() -> Dictionary:
	return {
		"event": String(event.id),
		"start": start_minute,
		"end": end_minute,
		"started": started,
		"finished": finished,
		"detail": detail,
	}


static func from_dict(data: Dictionary, events: Array[RandomEventData]) -> RandomEventPlan:
	var event_id: StringName = StringName(str(data.get("event", "")))
	for event: RandomEventData in events:
		if event.id == event_id:
			var plan: RandomEventPlan = RandomEventPlan.new(
				event, int(data.get("start", 0)), int(data.get("end", 0))
			)
			plan.started = bool(data.get("started", false))
			plan.finished = bool(data.get("finished", false))
			plan.detail = str(data.get("detail", ""))
			return plan
	return null

class_name DayStats
extends RefCounted
## Kennzahlen eines Arbeitstags für den Tagesabschluss.

var day: int = 1
var orders_completed: int = 0
var orders_late: int = 0
var complaints: int = 0
var revenue: int = 0
var material_costs: int = 0
var rent: int = 0
var salaries: int = 0
## Werkzeug und Reparaturen (z. B. gebrochener Fräser).
var tool_costs: int = 0
## Stromkosten laufen in Bruchteilen von Euro auf und werden am Tagesende gerundet.
var electricity_costs: float = 0.0
var reputation_start: int = 0
var reputation_end: int = 0


func _init(p_day: int = 1, p_reputation: int = 0) -> void:
	day = p_day
	reputation_start = p_reputation
	reputation_end = p_reputation


func get_electricity_costs() -> int:
	return roundi(electricity_costs)


func get_total_costs() -> int:
	return material_costs + rent + salaries + tool_costs + get_electricity_costs()


func get_profit() -> int:
	return revenue - get_total_costs()


func get_reputation_delta() -> int:
	return reputation_end - reputation_start

class_name GameClock
extends RefCounted
## Reine Uhr-Logik für einen Arbeitstag – ohne Szene testbar.

const MINUTES_PER_HOUR: int = 60
const MINUTES_PER_DAY: int = 24 * MINUTES_PER_HOUR
const DEFAULT_DAY_START_MINUTE: int = 7 * MINUTES_PER_HOUR
const DEFAULT_DAY_END_MINUTE: int = 16 * MINUTES_PER_HOUR
## Standard: 1 echte Sekunde = 1 Spielminute.
const DEFAULT_MINUTES_PER_REAL_SECOND: float = 1.0

var day_start_minute: int = DEFAULT_DAY_START_MINUTE
var day_end_minute: int = DEFAULT_DAY_END_MINUTE
## Zeitfaktor: Spielminuten pro echter Sekunde.
var minutes_per_real_second: float = DEFAULT_MINUTES_PER_REAL_SECOND
## Aktuelle Uhrzeit in Minuten seit Mitternacht.
var current_minute: float = DEFAULT_DAY_START_MINUTE
var running: bool = false


func start_day() -> void:
	current_minute = day_start_minute
	running = true


func stop() -> void:
	running = false


## Lässt `real_seconds` echte Zeit vergehen. Gibt die vergangenen Spielminuten zurück.
## Am Tagesende bleibt die Uhr stehen.
func advance(real_seconds: float) -> float:
	if not running or real_seconds <= 0.0:
		return 0.0
	var wanted: float = real_seconds * minutes_per_real_second
	var possible: float = minf(wanted, day_end_minute - current_minute)
	current_minute += possible
	if current_minute >= day_end_minute:
		current_minute = day_end_minute
		running = false
	return possible


func is_day_over() -> bool:
	return current_minute >= day_end_minute


func get_minute_of_day() -> int:
	return floori(current_minute)


## Anteil des Arbeitstags, der schon vergangen ist (0.0–1.0).
func get_day_progress() -> float:
	return clampf(
		(current_minute - day_start_minute) / float(day_end_minute - day_start_minute), 0.0, 1.0
	)


## Formatiert Minuten seit Mitternacht als „HH:MM“.
static func format_minute(minute_of_day: int) -> String:
	@warning_ignore("integer_division")
	var hours: int = minute_of_day / MINUTES_PER_HOUR
	return "%02d:%02d" % [hours, minute_of_day % MINUTES_PER_HOUR]


## Absolute Spielminute über alle Tage (Tag 1 beginnt bei 0).
static func to_absolute_minute(day: int, minute_of_day: int) -> int:
	return (day - 1) * MINUTES_PER_DAY + minute_of_day

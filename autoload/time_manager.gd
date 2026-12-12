extends Node
## Verwaltet die Spielzeit: Tagesbeginn/-ende, Pause und Zeitfaktor.
##
## Die Uhr-Logik steckt in `GameClock`; dieser Autoload treibt sie pro Frame an
## und meldet Änderungen über den `EventBus`. Hält der SceneTree an (Pause),
## steht auch die Spielzeit.

## Wählbare Zeitfaktoren (Spielminuten pro echter Sekunde).
const TIME_SCALES: Array[float] = [1.0, 2.0, 5.0, 10.0]

var clock: GameClock = GameClock.new()
var _day: int = 1


func _process(delta: float) -> void:
	if not clock.running:
		return
	var minutes: float = clock.advance(delta)
	if minutes > 0.0:
		EventBus.time_advanced.emit(minutes)
	if clock.is_day_over():
		EventBus.day_ended.emit(_day)


func start_day(day: int) -> void:
	_day = day
	clock.start_day()
	EventBus.day_started.emit(day)


## Uhr anhalten, ohne das Tagesende auszulösen (z. B. beim Verlassen ins Hauptmenü).
func stop_day() -> void:
	clock.stop()


func set_time_scale(minutes_per_real_second: float) -> void:
	clock.minutes_per_real_second = minutes_per_real_second


func get_time_scale() -> float:
	return clock.minutes_per_real_second


func get_minute_of_day() -> int:
	return clock.get_minute_of_day()


func get_day() -> int:
	return _day


## Aktuelle absolute Spielminute (für Deadlines über Tagesgrenzen hinweg).
func get_absolute_minute() -> int:
	return GameClock.to_absolute_minute(_day, clock.get_minute_of_day())


func get_time_text() -> String:
	return GameClock.format_minute(clock.get_minute_of_day())

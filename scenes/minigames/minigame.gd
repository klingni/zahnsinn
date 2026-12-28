class_name Minigame
extends Control
## Basis aller Minispiele. Die Spielszene ruft `begin` auf und wartet auf
## `finished` mit einem Ergebnis von 0.0 (schlecht) bis 1.0 (perfekt).

signal finished(score: float)

## Schlüssel im Kontext. Minispiele dürfen Zusatzergebnisse (z. B. die gewählte
## Farbe) in den Kontext schreiben; der Aufrufer liest sie danach aus.
const CONTEXT_ACTUAL_SHADE: String = "actual_shade"
const CONTEXT_SHADE_SCALE: String = "shade_scale"
const CONTEXT_CHOSEN_SHADE: String = "chosen_shade"
const CONTEXT_MATERIAL_COLOR: String = "material_color"
## Gipsarbeiten: Gipsart (`GypsumData`) und Pulvermenge in Gramm.
const CONTEXT_GYPSUM: String = "gypsum"
const CONTEXT_POWDER_G: String = "powder_g"
## Übersetzungsschlüssel, worum es in diesem Abschnitt geht (z. B. „Gegenkiefer“).
const CONTEXT_LABEL: String = "label"
## Ausgießen: Liegt ein präparierter Stumpf in der Abformung?
const CONTEXT_HAS_DIE: String = "has_die"
## Misslungen (z. B. Blase im Stumpf): Das Werkstück wird nicht eingelegt, der
## Schritt muss wiederholt werden. Die Meldung ist ein Übersetzungsschlüssel.
const CONTEXT_FAILED: String = "failed"
const CONTEXT_FAILED_MESSAGE: String = "failed_message"

## Arbeit in 3D: die Station, die gemeinsame Arbeitsansicht und der Text zum Abschnitt.
const CONTEXT_STATION: String = "station"
const CONTEXT_BENCH_VIEW: String = "bench_view"
const CONTEXT_STAGE_TEXT: String = "stage_text"
## Gebohrte Pinlöcher auf der Sockelplatte (`Array[Vector2]`, für das Setzen der Pins).
const CONTEXT_PIN_HOLES: String = "pin_holes"
## Restliche Verarbeitungszeit des angemischten Gipses (Gerätesekunden).
const CONTEXT_WORKING_SECONDS: String = "working_seconds"

const DEFAULT_GYPSUM: GypsumData = preload("res://data/materials/die_stone.tres")
const DEFAULT_POWDER_G: float = 100.0

## Platz, den das Minispiel im Fenster braucht.
@export var game_size: Vector2 = Vector2(520, 300)

## Angaben vom Aufrufer, z. B. die gesuchte Zahnfarbe.
var context: Dictionary = {}
var _done: bool = false


func begin(p_context: Dictionary) -> void:
	context = p_context
	custom_minimum_size = game_size
	_start()


## Wird beim Start aufgerufen; hier baut das Minispiel seinen Zustand auf.
func _start() -> void:
	pass


## Gipsart aus dem Kontext (Standard: Superhartgips).
func get_gypsum() -> GypsumData:
	var gypsum: GypsumData = context.get(CONTEXT_GYPSUM) as GypsumData
	return gypsum if gypsum != null else DEFAULT_GYPSUM


func get_powder_g() -> float:
	return float(context.get(CONTEXT_POWDER_G, DEFAULT_POWDER_G))


## Abschnitt als misslungen markieren (siehe `CONTEXT_FAILED`).
func _fail(message_key: String) -> void:
	context[CONTEXT_FAILED] = true
	context[CONTEXT_FAILED_MESSAGE] = message_key
	_finish(0.0)


func _finish(score: float) -> void:
	if _done:
		return
	_done = true
	finished.emit(clampf(score, 0.0, 1.0))

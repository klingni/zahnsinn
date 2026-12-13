class_name RandomEventDirector
extends Node
## Lässt Zufallsereignisse geschehen: plant morgens höchstens eines, startet
## und beendet es zur passenden Spielzeit und setzt die Auswirkungen um.
##
## Ereignisse dauern nie über den Feierabend hinaus. Gespeichert wird nur
## zwischen zwei Tagen – deshalb muss hier nichts gespeichert werden.

const GROUP: StringName = &"random_events"
const CONTENT: ContentData = preload("res://data/content.tres")
const VISITOR_SCENE: PackedScene = preload("res://scenes/events/visitor.tscn")
## Fräst gerade keine Maschine, versucht es der Fräserbruch so viel später erneut.
const RETRY_MINUTES: int = 30
## Wahrscheinlichkeit, dass ein Zahnarzt einen Eilauftrag mitbringt (sonst Fachgespräch).
const RUSH_ORDER_CHANCE: float = 0.5
## Anzahl der Sprüche EVENT_DENTIST_QUOTE_1 … _N.
const DENTIST_QUOTE_COUNT: int = 3

## Wo ein Zahnarzt steht, der persönlich vorbeischaut.
@export var visitor_spot: Node3D

var plan: RandomEventPlan
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _planner: RandomEventPlanner
var _visitor: Visitor


func _ready() -> void:
	add_to_group(GROUP)
	_rng.randomize()
	_planner = RandomEventPlanner.new(CONTENT.random_events, CONTENT.daily_event_chance, _rng)
	EventBus.day_started.connect(_on_day_started)
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.time_advanced.connect(_on_time_advanced)


## Ein Ereignis sofort auslösen (für Tests und zum Ausprobieren).
func trigger(event: RandomEventData) -> void:
	finish_active()
	plan = _planner.create_plan(event)
	var shift: int = TimeManager.get_minute_of_day() - plan.start_minute
	plan.start_minute += shift
	plan.end_minute = plan.end_minute + shift if event.end_minute <= 0 else maxi(plan.start_minute, event.end_minute)
	_start()


func is_active() -> bool:
	return plan != null and plan.started and not plan.finished


func _on_day_started(day: int) -> void:
	finish_active()
	plan = _planner.plan_day(day)


func _on_day_ended(_day: int) -> void:
	finish_active()
	plan = null


func _on_time_advanced(_minutes: float) -> void:
	if plan == null or plan.finished:
		return
	var minute: int = TimeManager.get_minute_of_day()
	if plan.is_due(minute):
		_start()
	elif plan.is_over(minute):
		finish_active()


func _start() -> void:
	plan.started = true
	match plan.event.kind:
		RandomEventData.Kind.POWER_OUTAGE:
			GameState.set_power(false)
			_post(plan.event.start_message)
		RandomEventData.Kind.TOOL_BREAK:
			_start_tool_break()
		RandomEventData.Kind.MATERIAL_DELAY:
			_start_material_delay()
		RandomEventData.Kind.DENTIST_VISIT:
			_start_dentist_visit()
	if plan.started and plan.end_minute <= plan.start_minute:
		plan.finished = true


## Beendet ein laufendes Ereignis (Ende der Dauer oder Feierabend).
func finish_active() -> void:
	if not is_active():
		return
	plan.finished = true
	match plan.event.kind:
		RandomEventData.Kind.POWER_OUTAGE:
			GameState.set_power(true)
			_post(plan.event.end_message)
		RandomEventData.Kind.MATERIAL_DELAY:
			GameState.set_shade_delayed(plan.detail, false)
			_post(plan.event.end_message, [TextFormat.shade(plan.detail)])
		RandomEventData.Kind.DENTIST_VISIT:
			if _visitor != null:
				_remove_visitor()
				GameState.change_reputation(plan.event.reputation_penalty)
				_post(plan.event.end_message, [_dentist_name()])


# --- Fräserbruch ---

func _start_tool_break() -> void:
	for node: Node in get_tree().get_nodes_in_group(Station.GROUP):
		var mill: MillingStation = node as MillingStation
		if mill == null or not mill.is_available() or not mill.is_milling():
			continue
		var order_id: int = mill.break_tool()
		_post(plan.event.start_message, [mill.processor.data.tool_cost, order_id])
		return
	# Gerade fräst niemand: später noch einmal versuchen oder ausfallen lassen.
	plan.started = false
	plan.start_minute += RETRY_MINUTES
	plan.end_minute = plan.start_minute
	if plan.start_minute > plan.event.latest_start:
		plan.finished = true


# --- Lieferverzug ---

func _start_material_delay() -> void:
	plan.detail = _pick_delayed_shade()
	if plan.detail.is_empty():
		plan.finished = true
		return
	GameState.set_shade_delayed(plan.detail, true)
	_post(plan.event.start_message, [TextFormat.shade(plan.detail), GameClock.format_minute(plan.end_minute)])


## Am liebsten eine Farbe, die gerade gebraucht wird – sonst irgendeine lieferbare.
func _pick_delayed_shade() -> String:
	var available: PackedStringArray = PackedStringArray()
	for material: MaterialData in GameState.get_available_materials():
		if not available.has(material.shade):
			available.append(material.shade)
	if available.is_empty():
		return ""
	var needed: PackedStringArray = PackedStringArray()
	for order: Order in OrderManager.get_open_orders():
		if available.has(order.shade) and not needed.has(order.shade):
			needed.append(order.shade)
	var pool: PackedStringArray = needed if not needed.is_empty() else available
	return pool[_rng.randi_range(0, pool.size() - 1)]


# --- Zahnarztbesuch ---

func _start_dentist_visit() -> void:
	var practice: PracticeData = _pick_visiting_practice()
	if practice == null or visitor_spot == null:
		plan.finished = true
		return
	plan.detail = String(practice.id)
	_visitor = VISITOR_SCENE.instantiate() as Visitor
	_visitor.practice = practice
	visitor_spot.add_child(_visitor)
	_visitor.talked_to.connect(_on_visitor_talked_to)
	EventBus.sound_requested.emit(&"door_bell")
	_post(plan.event.start_message, [_dentist_name()])


func _pick_visiting_practice() -> PracticeData:
	var eligible: Array[PracticeData] = []
	for practice: PracticeData in CONTENT.practices:
		if GameState.reputation >= practice.min_reputation:
			eligible.append(practice)
	if eligible.is_empty():
		return null
	return eligible[_rng.randi_range(0, eligible.size() - 1)]


## Mal will der Zahnarzt nur fachsimpeln, mal bringt er einen Eilauftrag mit.
func _on_visitor_talked_to() -> void:
	var practice: PracticeData = _visitor.practice
	_remove_visitor()
	plan.finished = true
	if _rng.randf() < RUSH_ORDER_CHANCE:
		var order: Order = OrderManager.add_hand_delivered_rush_order(practice)
		_post("EVENT_DENTIST_RUSH", [_dentist_name(), order.id])
	else:
		GameState.change_reputation(plan.event.reputation_reward)
		var quote: String = "EVENT_DENTIST_QUOTE_%d" % _rng.randi_range(1, DENTIST_QUOTE_COUNT)
		_post("EVENT_DENTIST_CONSULT", [_dentist_name(), tr(quote), plan.event.reputation_reward])


func _remove_visitor() -> void:
	if _visitor != null:
		_visitor.queue_free()
		_visitor = null


func _dentist_name() -> String:
	var practice: PracticeData = CONTENT.find_practice(StringName(plan.detail))
	return tr(practice.dentist_name) if practice != null else ""


func _post(message_key: String, args: Array = []) -> void:
	if message_key.is_empty():
		return
	var text: String = tr(message_key)
	EventBus.notification_posted.emit(text % args if not args.is_empty() else text)

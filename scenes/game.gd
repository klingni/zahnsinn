extends Node
## Spielszene: verbindet Labor, Spieler und UI und steuert den Spielablauf
## (Tagesstart, Pause, Tagesende, Shop, Speichern, Mausfang).

const CONTENT: ContentData = preload("res://data/content.tres")
const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"

var _modal_count: int = 0
var _day_running: bool = false
## Arbeitet der Spieler gerade in 3D an einem Platz? Dann bleibt die Maus gefangen.
var _bench_active: bool = false
var _bench_input: bool = false
## Wurde die Maus seit dem letzten Fortsetzen tatsächlich gefangen?
## (Im Browser geht das erst nach einem Klick – siehe `_watch_mouse_capture`.)
var _was_captured: bool = false

@onready var _player: Player = $Player
@onready var _spawn: Marker3D = $Lab/PlayerSpawn
@onready var _pause_menu: PauseMenu = $UI/PauseMenu
@onready var _day_end_screen: DayEndScreen = $UI/DayEndScreen
@onready var _shop_screen: ShopScreen = $UI/ShopScreen


func _ready() -> void:
	GameLocale.apply()
	_player.global_transform = _spawn.global_transform
	WorldPersistence.apply(get_tree(), _player, SaveManager.take_pending_world(), CONTENT)
	EventBus.modal_ui_changed.connect(_on_modal_ui_changed)
	EventBus.bench_work_changed.connect(_on_bench_work_changed)
	EventBus.day_ended.connect(_on_day_ended)
	_pause_menu.resume_requested.connect(_resume)
	_pause_menu.main_menu_requested.connect(_go_to_main_menu)
	_day_end_screen.continue_requested.connect(_shop_screen.open)
	_shop_screen.next_day_requested.connect(_on_next_day_requested)
	_pause(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if get_tree().paused:
			if _day_running:
				_resume()
		elif _modal_count == 0:
			_pause(false)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("open_orders") and _is_playing():
		EventBus.order_board_requested.emit()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (_is_playing() or _bench_input) and not Settings.is_touch_enabled():
		# Maus erneut fangen, falls sie verloren ging (z. B. Fensterwechsel)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	_watch_mouse_capture()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _is_playing():
		_pause(false)


func _is_playing() -> bool:
	return _day_running and not get_tree().paused and _modal_count == 0


## Im Browser gibt die Esc-Taste den Mauszeiger frei, ohne dass das Spiel
## die Taste sieht. Geht der Zeigerfang verloren, öffnen wir deshalb die Pause.
func _watch_mouse_capture() -> void:
	if not _is_playing() or Settings.is_touch_enabled():
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_was_captured = true
	elif _was_captured:
		_pause(false)


## `is_start_screen`: Bildschirm „Tag N – Arbeitstag beginnen“ statt Pause.
func _pause(is_start_screen: bool) -> void:
	get_tree().paused = true
	_pause_menu.open(is_start_screen, GameState.day)
	_apply_input_state()


func _resume() -> void:
	get_tree().paused = false
	_pause_menu.close()
	if not _day_running:
		_day_running = true
		TimeManager.start_day(GameState.day)
	_apply_input_state()


func _apply_input_state() -> void:
	var playing: bool = _is_playing()
	_player.input_enabled = playing
	_was_captured = false
	# Mit Touch-Steuerung bleibt der Zeiger frei (kein Zeigerfang auf dem Handy).
	_update_bench_input()
	var capture: bool = (playing or _bench_input) and not Settings.is_touch_enabled()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE


## Der Arbeitsplatz zählt selbst als ein Fenster; liegt noch eines darüber
## (z. B. der Tagesabschluss), gehören Maus und Tasten diesem.
func _update_bench_input() -> void:
	var is_enabled: bool = _bench_active and _modal_count <= 1 and not get_tree().paused
	if is_enabled == _bench_input:
		return
	_bench_input = is_enabled
	EventBus.bench_input_changed.emit(is_enabled)


func _on_modal_ui_changed(is_open: bool) -> void:
	_modal_count = maxi(_modal_count + (1 if is_open else -1), 0)
	_apply_input_state()


func _on_bench_work_changed(is_active: bool) -> void:
	_bench_active = is_active
	_apply_input_state()


func _on_day_ended(_day: int) -> void:
	_day_end_screen.open(GameState.day_stats)


## Nach dem Shop: Tag weiterzählen, automatisch speichern, neuen Tag starten.
func _on_next_day_requested() -> void:
	GameState.advance_day()
	if not SaveManager.save_game(WorldPersistence.collect(get_tree(), _player)):
		EventBus.notification_posted.emit(tr("MSG_SAVE_FAILED"))
	TimeManager.start_day(GameState.day)


func _go_to_main_menu() -> void:
	TimeManager.stop_day()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

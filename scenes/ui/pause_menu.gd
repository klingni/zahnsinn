class_name PauseMenu
extends Control
## Start- und Pausenmenü: Weiter, Zeitfaktor, Minispiele an/aus, Einstellungen, Beenden.
## Sieht aus wie ein Klemmbrett; der Laborzettel links zeigt den aktuellen Stand.

signal resume_requested
signal main_menu_requested

## Kurzes Aufploppen des Klemmbretts beim Öffnen.
const POP_SCALE: float = 0.92
const POP_SECONDS: float = 0.22

@onready var _center: Control = %Center
@onready var _controls: HFlowContainer = %Controls
@onready var _slip_day: Label = %SlipDay
@onready var _slip_time: Label = %SlipTime
@onready var _slip_money: Label = %SlipMoney
@onready var _slip_reputation: Label = %SlipReputation
@onready var _slip_orders: Label = %SlipOrders
@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _resume_button: Button = %ResumeButton
@onready var _time_scale: OptionButton = %TimeScaleOption
@onready var _minigames: CheckButton = %MinigamesToggle
@onready var _settings_button: Button = %SettingsButton
@onready var _skip_tutorial_button: Button = %SkipTutorialButton
@onready var _settings_menu: SettingsMenu = %SettingsMenu
@onready var _quit_button: Button = %QuitButton
@onready var _main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	visible = false
	KeyHint.fill_overview(_controls, tr("PAUSE_CONTROLS"))
	_resume_button.pressed.connect(func() -> void: resume_requested.emit())
	_quit_button.pressed.connect(func() -> void: get_tree().quit())
	_main_menu_button.pressed.connect(func() -> void: main_menu_requested.emit())
	# Im Browser gibt es nichts zu beenden.
	_quit_button.visible = not OS.has_feature("web")
	for scale: float in TimeManager.TIME_SCALES:
		var minutes: int = roundi(scale)
		_time_scale.add_item(tr_n("TIMESCALE_OPTION", "TIMESCALE_OPTION_PLURAL", minutes) % minutes)
	_time_scale.item_selected.connect(_on_time_scale_selected)
	_minigames.toggled.connect(func(on: bool) -> void: GameState.minigames_enabled = on)
	_settings_button.pressed.connect(_settings_menu.open.bind(false))
	_settings_menu.closed.connect(_settings_button.grab_focus)
	_skip_tutorial_button.pressed.connect(func() -> void:
		GameState.set_tutorial_step(TutorialProgress.FINISHED)
		_skip_tutorial_button.visible = false
	)


func open(is_start_screen: bool, day: int) -> void:
	_title.text = tr("START_DAY_TITLE") % day if is_start_screen else tr("PAUSE_TITLE")
	_subtitle.visible = is_start_screen
	_skip_tutorial_button.visible = GameState.is_tutorial_active()
	_resume_button.text = tr("START_BUTTON") if is_start_screen else tr("PAUSE_RESUME")
	_time_scale.selected = maxi(TimeManager.TIME_SCALES.find(TimeManager.get_time_scale()), 0)
	_minigames.set_pressed_no_signal(GameState.minigames_enabled)
	_fill_slip(day)
	visible = true
	_resume_button.grab_focus()
	_play_pop()


func close() -> void:
	_settings_menu.close()
	visible = false


func is_settings_open() -> bool:
	return _settings_menu.visible


func _fill_slip(day: int) -> void:
	_slip_day.text = str(day)
	_slip_time.text = TimeManager.get_time_text()
	_slip_money.text = tr("HUD_MONEY") % GameState.money
	_slip_reputation.text = str(GameState.reputation)
	_slip_orders.text = str(OrderManager.get_open_orders().size())


func _play_pop() -> void:
	_center.pivot_offset = _center.size * 0.5
	_center.scale = Vector2.ONE * POP_SCALE
	var tween: Tween = create_tween()
	tween.tween_property(_center, "scale", Vector2.ONE, POP_SECONDS) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_time_scale_selected(index: int) -> void:
	TimeManager.set_time_scale(TimeManager.TIME_SCALES[index])

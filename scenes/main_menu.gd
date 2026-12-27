extends Control
## Hauptmenü: Weiterspielen (falls ein Spielstand existiert), Neues Spiel,
## Einstellungen, Beenden. Im Hintergrund steht das echte Labor.

const GAME_SCENE: String = "res://scenes/game.tscn"

@onready var _continue_button: Button = %ContinueButton
@onready var _new_game_button: Button = %NewGameButton
@onready var _new_game_hint: Label = %NewGameHint
@onready var _tutorial_toggle: CheckButton = %TutorialToggle
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton
@onready var _settings_menu: SettingsMenu = %SettingsMenu


func _ready() -> void:
	GameLocale.apply()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var has_save: bool = SaveManager.has_save()
	_continue_button.visible = has_save
	_new_game_hint.visible = has_save
	if not has_save:
		_new_game_button.theme_type_variation = &"MainButton"
		_new_game_button.icon = _continue_button.icon
	if has_save:
		_continue_button.text = tr("MENU_CONTINUE") % SaveManager.get_saved_day()
	_continue_button.pressed.connect(_on_continue_pressed)
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_settings_button.pressed.connect(_settings_menu.open.bind(true))
	_settings_menu.closed.connect(_settings_button.grab_focus)
	# Neue Sprache: Menü neu aufbauen, damit alle Texte wechseln.
	_settings_menu.language_changed.connect(func() -> void: get_tree().reload_current_scene())
	# Im Browser gibt es nichts zu beenden.
	_quit_button.visible = not OS.has_feature("web")
	_quit_button.pressed.connect(func() -> void: get_tree().quit())
	(_continue_button if has_save else _new_game_button).grab_focus()


func _on_continue_pressed() -> void:
	if SaveManager.load_game():
		get_tree().change_scene_to_file(GAME_SCENE)


func _on_new_game_pressed() -> void:
	SaveManager.start_new_game(_tutorial_toggle.button_pressed)
	get_tree().change_scene_to_file(GAME_SCENE)

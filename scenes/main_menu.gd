extends Control
## Hauptmenü: Weiterspielen (falls ein Spielstand existiert), Neues Spiel, Beenden.

const GAME_SCENE: String = "res://scenes/game.tscn"

@onready var _continue_button: Button = %ContinueButton
@onready var _new_game_button: Button = %NewGameButton
@onready var _new_game_hint: Label = %NewGameHint
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	GameLocale.apply()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var has_save: bool = SaveManager.has_save()
	_continue_button.visible = has_save
	_new_game_hint.visible = has_save
	if has_save:
		_continue_button.text = tr("MENU_CONTINUE") % SaveManager.get_saved_day()
	_continue_button.pressed.connect(_on_continue_pressed)
	_new_game_button.pressed.connect(_on_new_game_pressed)
	# Im Browser gibt es nichts zu beenden.
	_quit_button.visible = not OS.has_feature("web")
	_quit_button.pressed.connect(func() -> void: get_tree().quit())
	(_continue_button if has_save else _new_game_button).grab_focus()


func _on_continue_pressed() -> void:
	if SaveManager.load_game():
		get_tree().change_scene_to_file(GAME_SCENE)


func _on_new_game_pressed() -> void:
	SaveManager.start_new_game()
	get_tree().change_scene_to_file(GAME_SCENE)

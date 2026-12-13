extends Node
## Spieler-Einstellungen (Lautstärke, Maus, Grafik, Sprache). Unabhängig vom
## Spielstand in `user://settings.cfg` gespeichert – auch im Browser (IndexedDB).

const PATH: String = "user://settings.cfg"
const SECTION: String = "settings"
const BUS_MASTER: StringName = &"Master"
const BUS_EFFECTS: StringName = &"Effects"
## Sprache „auto“ = Systemsprache (Deutsch, sonst Englisch).
const LANGUAGE_AUTO: String = "auto"
const LANGUAGES: PackedStringArray = ["auto", "de", "en"]
const MOUSE_SENSITIVITY_MIN: float = 0.25
const MOUSE_SENSITIVITY_MAX: float = 3.0
## Touch-Steuerung: „auto“ = nur auf Smartphones und Tablets.
const TOUCH_AUTO: String = "auto"
const TOUCH_MODES: PackedStringArray = ["auto", "on", "off"]
const RENDER_SCALE_MIN: float = 0.5
const RENDER_SCALE_MAX: float = 1.0

## Lautstärken 0.0–1.0.
var master_volume: float = 0.8
var effects_volume: float = 0.8
## Faktor auf die Grund-Empfindlichkeit des Spielers.
var mouse_sensitivity: float = 1.0
var shadows: bool = true
## Auflösung der 3D-Ansicht (weniger = flüssiger auf schwachen Rechnern).
var render_scale: float = 1.0
var fullscreen: bool = false
var language: String = LANGUAGE_AUTO
var touch_controls: String = TOUCH_AUTO

var _file: String = PATH


func _ready() -> void:
	load_settings()
	apply()


## Für Tests: anderen Speicherort verwenden.
func use_path(path: String) -> void:
	_file = path


func load_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(_file) != OK:
		return
	master_volume = clampf(float(config.get_value(SECTION, "master_volume", master_volume)), 0.0, 1.0)
	effects_volume = clampf(float(config.get_value(SECTION, "effects_volume", effects_volume)), 0.0, 1.0)
	mouse_sensitivity = clampf(
		float(config.get_value(SECTION, "mouse_sensitivity", mouse_sensitivity)),
		MOUSE_SENSITIVITY_MIN, MOUSE_SENSITIVITY_MAX
	)
	shadows = bool(config.get_value(SECTION, "shadows", shadows))
	render_scale = clampf(float(config.get_value(SECTION, "render_scale", render_scale)), RENDER_SCALE_MIN, RENDER_SCALE_MAX)
	fullscreen = bool(config.get_value(SECTION, "fullscreen", fullscreen))
	var saved_language: String = str(config.get_value(SECTION, "language", language))
	language = saved_language if LANGUAGES.has(saved_language) else LANGUAGE_AUTO
	var saved_touch: String = str(config.get_value(SECTION, "touch_controls", touch_controls))
	touch_controls = saved_touch if TOUCH_MODES.has(saved_touch) else TOUCH_AUTO


func save_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value(SECTION, "master_volume", master_volume)
	config.set_value(SECTION, "effects_volume", effects_volume)
	config.set_value(SECTION, "mouse_sensitivity", mouse_sensitivity)
	config.set_value(SECTION, "shadows", shadows)
	config.set_value(SECTION, "render_scale", render_scale)
	config.set_value(SECTION, "fullscreen", fullscreen)
	config.set_value(SECTION, "language", language)
	config.set_value(SECTION, "touch_controls", touch_controls)
	if config.save(_file) != OK:
		push_warning("Einstellungen konnten nicht gespeichert werden: %s" % _file)


## Alle Einstellungen anwenden und Interessenten benachrichtigen.
func apply() -> void:
	_set_bus_volume(BUS_MASTER, master_volume)
	_set_bus_volume(BUS_EFFECTS, effects_volume)
	get_tree().root.scaling_3d_scale = render_scale
	_apply_window_mode()
	GameLocale.apply()
	EventBus.settings_changed.emit()


## Wird mit Joystick und Touch-Knöpfen gespielt statt mit Maus und Tastatur?
func is_touch_enabled() -> bool:
	match touch_controls:
		"on":
			return true
		"off":
			return false
	return is_mobile_device()


static func is_mobile_device() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## Sprache, die tatsächlich gilt („auto“ aufgelöst).
func get_effective_language() -> String:
	if language != LANGUAGE_AUTO:
		return language
	return "de" if OS.get_locale_language() == "de" else "en"


func _set_bus_volume(bus_name: StringName, volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, volume <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))


func _apply_window_mode() -> void:
	# Headless (Tests, Server) hat kein Fenster.
	if DisplayServer.get_name() == "headless":
		return
	var wanted: DisplayServer.WindowMode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if DisplayServer.window_get_mode() != wanted:
		DisplayServer.window_set_mode(wanted)

extends GutTest
## Einstellungen: Speichern, Laden, Begrenzen auf gültige Werte.

const TEST_PATH: String = "user://test_settings.cfg"

var _backup: Dictionary = {}


func before_each() -> void:
	for key: String in ["master_volume", "effects_volume", "mouse_sensitivity", "shadows", "render_scale", "language"]:
		_backup[key] = Settings.get(key)
	Settings.use_path(TEST_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func after_each() -> void:
	for key: String in _backup:
		Settings.set(key, _backup[key])
	Settings.use_path(Settings.PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Settings.apply()


func test_save_and_load_roundtrip() -> void:
	Settings.master_volume = 0.3
	Settings.mouse_sensitivity = 1.5
	Settings.shadows = false
	Settings.language = "en"
	Settings.save_settings()
	Settings.master_volume = 1.0
	Settings.mouse_sensitivity = 1.0
	Settings.shadows = true
	Settings.language = "de"
	Settings.load_settings()
	assert_almost_eq(Settings.master_volume, 0.3, 0.001)
	assert_almost_eq(Settings.mouse_sensitivity, 1.5, 0.001)
	assert_false(Settings.shadows)
	assert_eq(Settings.language, "en")


func test_invalid_values_are_clamped() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value(Settings.SECTION, "master_volume", 7.0)
	config.set_value(Settings.SECTION, "mouse_sensitivity", 0.0)
	config.set_value(Settings.SECTION, "language", "klingonisch")
	config.save(TEST_PATH)
	Settings.load_settings()
	assert_almost_eq(Settings.master_volume, 1.0, 0.001)
	assert_almost_eq(Settings.mouse_sensitivity, Settings.MOUSE_SENSITIVITY_MIN, 0.001)
	assert_eq(Settings.language, Settings.LANGUAGE_AUTO)


func test_language_choice_sets_locale() -> void:
	Settings.language = "en"
	Settings.apply()
	assert_eq(TranslationServer.get_locale(), "en")
	Settings.language = "de"
	Settings.apply()
	assert_eq(TranslationServer.get_locale(), "de")


func test_volume_sets_audio_bus() -> void:
	Settings.effects_volume = 0.0
	Settings.apply()
	var index: int = AudioServer.get_bus_index(Settings.BUS_EFFECTS)
	assert_true(index >= 0, "Bus „Effects“ fehlt")
	assert_true(AudioServer.is_bus_mute(index))

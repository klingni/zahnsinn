extends Node
## Speichert und lädt den Spielstand als JSON nach user://.
## Im Web-Export legt Godot user:// automatisch in IndexedDB ab.
##
## Gespeichert wird jeweils zu Beginn eines Tages (nach dem Shop). Der
## Spielstand besteht aus GameState, Aufträgen und dem Zustand der Welt
## (Werkstücke in Stationen, in der Hand und abgelegt). Die Welt wird von der
## Spielszene geliefert und nach dem Laden über `take_pending_world()` wieder
## an sie übergeben.

const DEFAULT_SAVE_PATH: String = "user://savegame.json"
const KEY_VERSION: String = "version"
const KEY_GAME_STATE: String = "game_state"
const KEY_ORDERS: String = "orders"
const KEY_WORLD: String = "world"

## Speicherort; Tests verwenden einen eigenen Pfad.
var save_path: String = DEFAULT_SAVE_PATH
var _pending_world: Dictionary = {}


func has_save() -> bool:
	return FileAccess.file_exists(save_path) and not _read_file().is_empty()


## Tag des gespeicherten Spielstands (0, wenn keiner da ist).
func get_saved_day() -> int:
	var game_state: Dictionary = _read_file().get(KEY_GAME_STATE, {}) as Dictionary
	return int(game_state.get("day", 0))


func save_game(world: Dictionary) -> bool:
	var data: Dictionary = {
		KEY_VERSION: SaveCodec.SAVE_VERSION,
		KEY_GAME_STATE: GameState.to_dict(),
		KEY_ORDERS: OrderManager.to_dict(),
		KEY_WORLD: world,
	}
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("Spielstand konnte nicht geschrieben werden: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


## Lädt den Spielstand in GameState und OrderManager. Die Weltdaten liegen
## danach für die Spielszene bereit.
func load_game() -> bool:
	var data: Dictionary = _read_file()
	if data.is_empty():
		return false
	GameState.from_dict(data.get(KEY_GAME_STATE, {}) as Dictionary)
	OrderManager.from_dict(data.get(KEY_ORDERS, {}) as Dictionary)
	_pending_world = data.get(KEY_WORLD, {}) as Dictionary
	return true


func start_new_game(with_tutorial: bool = false) -> void:
	GameState.reset(with_tutorial)
	OrderManager.reset()
	_pending_world = {}


## Gibt die geladenen Weltdaten einmalig heraus.
func take_pending_world() -> Dictionary:
	var world: Dictionary = _pending_world
	_pending_world = {}
	return world


func delete_save() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))


func _read_file() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK:
		push_warning("Spielstand ist beschädigt und wird ignoriert: %s" % json.get_error_message())
		return {}
	var parsed: Variant = json.data
	if not parsed is Dictionary:
		push_warning("Spielstand ist beschädigt und wird ignoriert.")
		return {}
	var data: Dictionary = parsed as Dictionary
	if int(data.get(KEY_VERSION, 0)) != SaveCodec.SAVE_VERSION:
		push_warning("Spielstand hat eine unbekannte Version und wird ignoriert.")
		return {}
	return data

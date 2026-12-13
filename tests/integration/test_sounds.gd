extends GutTest
## Geräusche: Arbeitsschleife an Stationen, globale Geräusche.

const CAD_SCENE: PackedScene = preload("res://scenes/stations/cad_station.tscn")
const CROWN: OrderTypeData = preload("res://data/order_types/zirconia_crown.tres")
## Länger als StationSound.SILENCE_AFTER_MSEC.
const WAIT_FOR_SILENCE: float = 0.45

var _station: Station


func before_each() -> void:
	_station = CAD_SCENE.instantiate() as Station
	add_child_autofree(_station)
	await wait_process_frames(1)


func test_manual_work_plays_loop_and_falls_silent() -> void:
	var workpiece: Workpiece = Workpiece.new(1, CROWN)
	workpiece.state = Workpiece.State.SCAN
	assert_true(_station.insert_by_staff(workpiece))
	assert_false(_station._sound.is_looping(), "Ohne Bediener läuft nichts")
	_station.begin_staff_work(1, 1.0, 0)
	EventBus.time_advanced.emit(1.0)
	assert_true(_station._sound.is_looping(), "Tastatur klappert beim Konstruieren")
	await wait_seconds(WAIT_FOR_SILENCE)
	assert_false(_station._sound.is_looping(), "Ohne vergehende Spielzeit wird es still")
	_station.end_staff_work(1)


func test_every_station_sound_is_a_loop() -> void:
	for path: String in DirAccess.get_files_at("res://data/stations"):
		if not path.ends_with(".tres"):
			continue
		var data: StationData = load("res://data/stations/" + path) as StationData
		for stream: AudioStream in [data.manual_sound, data.machine_sound]:
			if stream == null:
				continue
			var wav: AudioStreamWAV = stream as AudioStreamWAV
			assert_ne(wav.loop_mode, AudioStreamWAV.LOOP_DISABLED, "%s: Schleife erwartet" % path)


func test_sound_board_knows_all_requested_sounds() -> void:
	for sound: StringName in [&"tool_break", &"door_bell", &"cash", &"click"]:
		assert_true(SoundBoard.SOUNDS.has(sound), "%s fehlt" % sound)

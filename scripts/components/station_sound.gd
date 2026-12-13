class_name StationSound
extends Node3D
## Geräusche einer Station: eine Arbeitsschleife (Handarbeit oder Maschine)
## und ein Fertig-Signal. Die Schleife verstummt von selbst, wenn keine
## Spielzeit mehr vergeht (Pause, Menü) oder die Arbeit ruht.

const BUS: StringName = &"Effects"
## Nach so vielen echten Millisekunden ohne Arbeit verstummt die Schleife.
const SILENCE_AFTER_MSEC: int = 300
## Ab dieser Entfernung (m) ist die Station nicht mehr zu hören.
const MAX_DISTANCE: float = 14.0
const UNIT_SIZE: float = 3.0
const LOOP_VOLUME_DB: float = -8.0
const FINISH_VOLUME_DB: float = -2.0

var _loop: AudioStreamPlayer3D
var _finish: AudioStreamPlayer3D
var _active_until_msec: int = 0


func _ready() -> void:
	_loop = _create_player(LOOP_VOLUME_DB)
	_finish = _create_player(FINISH_VOLUME_DB)


## Meldet Arbeit im aktuellen Spielzeit-Schritt; `stream` ist die passende Schleife.
func pulse(stream: AudioStream) -> void:
	if stream == null:
		return
	_active_until_msec = Time.get_ticks_msec() + SILENCE_AFTER_MSEC
	if _loop.stream != stream:
		_loop.stream = stream
		_loop.play()
	elif not _loop.playing:
		_loop.play()


func play_finish(stream: AudioStream) -> void:
	if stream == null:
		return
	_finish.stream = stream
	_finish.play()


func is_looping() -> bool:
	return _loop.playing


func _process(_delta: float) -> void:
	if _loop.playing and Time.get_ticks_msec() > _active_until_msec:
		_loop.stop()


func _create_player(volume_db: float) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.bus = BUS
	player.volume_db = volume_db
	player.max_distance = MAX_DISTANCE
	player.unit_size = UNIT_SIZE
	add_child(player)
	return player

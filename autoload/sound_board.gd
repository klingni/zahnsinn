extends Node
## Nicht-räumliche Geräusche: Oberfläche (Klicks), Aufträge, Geld, Ereignisse.
## Hört auf den EventBus; Stationsgeräusche spielt dagegen `StationSound` im Raum.

const BUS: StringName = &"Effects"
## Gleichzeitig spielbare Geräusche.
const VOICES: int = 6
## Dasselbe Geräusch frühestens nach so vielen Millisekunden erneut
## (morgens kommen viele Aufträge auf einmal).
const REPEAT_GAP_MSEC: int = 400

const SOUNDS: Dictionary[StringName, AudioStream] = {
	&"click": preload("res://audio/click.wav"),
	&"pick_up": preload("res://audio/pick_up.wav"),
	&"put_down": preload("res://audio/put_down.wav"),
	&"phone_ring": preload("res://audio/phone_ring.wav"),
	&"order_in": preload("res://audio/order_in.wav"),
	&"cash": preload("res://audio/cash.wav"),
	&"complaint": preload("res://audio/complaint.wav"),
	&"power_down": preload("res://audio/power_down.wav"),
	&"power_up": preload("res://audio/power_up.wav"),
	&"tool_break": preload("res://audio/tool_break.wav"),
	&"door_bell": preload("res://audio/door_bell.wav"),
}

var _players: Array[AudioStreamPlayer] = []
var _last_played_msec: Dictionary[StringName, int] = {}


func _ready() -> void:
	# Klicks auch im Pausenmenü
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in VOICES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = BUS
		add_child(player)
		_players.append(player)
	get_tree().node_added.connect(_on_node_added)
	EventBus.sound_requested.connect(play)
	EventBus.order_received.connect(_on_order_received)
	EventBus.order_completed.connect(func(_id: int, _pay: int, _rep: int, _late: bool) -> void: play(&"cash"))
	EventBus.order_complaint.connect(func(_id: int, _rep: int) -> void: play(&"complaint"))
	EventBus.order_deadline_missed.connect(func(_id: int, _rep: int) -> void: play(&"complaint"))
	EventBus.power_changed.connect(func(is_on: bool) -> void: play(&"power_up" if is_on else &"power_down"))
	EventBus.held_workpiece_changed.connect(
		func(workpiece: Workpiece) -> void: play(&"pick_up" if workpiece != null else &"put_down")
	)


func play(sound: StringName) -> void:
	var stream: AudioStream = SOUNDS.get(sound)
	if stream == null:
		push_warning("Unbekanntes Geräusch: %s" % sound)
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_played_msec.get(sound, -REPEAT_GAP_MSEC) < REPEAT_GAP_MSEC:
		return
	_last_played_msec[sound] = now
	var player: AudioStreamPlayer = _free_player()
	player.stream = stream
	player.play()


func _free_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _players:
		if not player.playing:
			return player
	return _players[0]


func _on_order_received(order_id: int) -> void:
	var order: Order = OrderManager.get_order(order_id)
	play(&"phone_ring" if order != null and order.is_rush else &"order_in")


## Jeder Knopf im Spiel klickt.
func _on_node_added(node: Node) -> void:
	var button: BaseButton = node as BaseButton
	if button != null and not button.pressed.is_connected(_on_button_pressed):
		button.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	play(&"click")

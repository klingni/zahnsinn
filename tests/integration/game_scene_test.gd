class_name GameSceneTest
extends GutTest
## Gemeinsame Basis für Integrationstests mit der echten Spielszene.
## Startet ein neues Spiel mit leerer, kontrollierter Auftragsliste.

const GAME_SCENE: PackedScene = preload("res://scenes/game.tscn")
const CONTENT: ContentData = preload("res://data/content.tres")
const TEST_SAVE_PATH: String = "user://test_savegame.json"

var game: Node
var player: Player


func before_each() -> void:
	SaveManager.save_path = TEST_SAVE_PATH
	SaveManager.delete_save()
	SaveManager.start_new_game()
	await start_game()
	OrderManager.reset()


func after_each() -> void:
	await stop_game()
	SaveManager.delete_save()
	SaveManager.save_path = SaveManager.DEFAULT_SAVE_PATH


func start_game() -> void:
	game = GAME_SCENE.instantiate()
	add_child(game)
	await wait_physics_frames(2)
	player = game.get_node("Player") as Player
	# Startbildschirm bestätigen → Tag beginnt
	(game.get_node("UI/PauseMenu") as PauseMenu).resume_requested.emit()


func stop_game() -> void:
	TimeManager.stop_day()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.queue_free()
	await wait_physics_frames(1)


func station(node_name: String) -> Station:
	return game.get_node("Lab/Stations/" + node_name) as Station


## Fügt einen wartenden Auftrag mit bekannten Werten hinzu.
func add_waiting_order(shade: String = "A2", is_rush: bool = false) -> Order:
	var order: Order = Order.new()
	order.order_type = CONTENT.order_types[0]
	order.practice = CONTENT.practices[0]
	order.tooth = 36
	order.shade = shade
	order.is_rush = is_rush
	order.status = Order.Status.WAITING
	order.arrival = TimeManager.get_absolute_minute()
	order.deadline = TimeManager.get_absolute_minute() + GameClock.MINUTES_PER_DAY
	OrderManager.add_order(order)
	return order


func material_for(shade: String) -> MaterialData:
	for material: MaterialData in CONTENT.materials:
		if material.shade == shade:
			return material
	return null


## Spieler an die Station stellen, Spielzeit laufen lassen, Werkstück entnehmen.
func work_at(target: Station, minutes: float) -> void:
	target._on_operator_zone_body_entered(player)
	EventBus.time_advanced.emit(minutes)
	target._on_operator_zone_body_exited(player)
	assert_true(target.processor.has_finished_job(), "%s sollte fertig sein" % target.name)
	target.interact(player)


## Nimmt den nächsten Auftrag am Auftragseingang an (Werkstück SCAN in der Hand).
func take_scan() -> void:
	var intake: Station = station("IntakeStation")
	intake.interact(player)
	work_at(intake, intake.processor.data.get_total_minutes())

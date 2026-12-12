class_name WorldPersistence
extends RefCounted
## Sammelt den speicherbaren Zustand der Spielwelt (Werkstücke in Stationen,
## in der Hand und abgelegt) und stellt ihn wieder her.

const KEY_STATIONS: String = "stations"
const KEY_HELD: String = "held"
const KEY_DROPPED: String = "dropped"
const KEY_WORKPIECE: String = "workpiece"
const KEY_POSITION: String = "position"
const KEY_ROTATION: String = "rotation_y"


static func collect(tree: SceneTree, player: Player) -> Dictionary:
	var stations: Dictionary = {}
	for node: Node in tree.get_nodes_in_group(Station.GROUP):
		var station: Station = node as Station
		stations[String(station.name)] = station.get_save_data()
	var dropped: Array[Dictionary] = []
	for node: Node in tree.get_nodes_in_group(DroppedWorkpiece.GROUP):
		var item: DroppedWorkpiece = node as DroppedWorkpiece
		if item.is_queued_for_deletion():
			continue
		dropped.append({
			KEY_WORKPIECE: SaveCodec.workpiece_to_dict(item.workpiece),
			KEY_POSITION: SaveCodec.vector3_to_array(item.global_position),
			KEY_ROTATION: item.rotation.y,
		})
	var held: Variant = null
	if player.is_holding():
		held = SaveCodec.workpiece_to_dict(player.held)
	return {KEY_STATIONS: stations, KEY_HELD: held, KEY_DROPPED: dropped}


static func apply(tree: SceneTree, player: Player, world: Dictionary, content: ContentData) -> void:
	if world.is_empty():
		return
	var stations: Dictionary = world.get(KEY_STATIONS, {}) as Dictionary
	for node: Node in tree.get_nodes_in_group(Station.GROUP):
		var station: Station = node as Station
		var station_data: Variant = stations.get(String(station.name))
		if station_data is Dictionary:
			station.load_save_data(station_data as Dictionary, content)
	var held: Variant = world.get(KEY_HELD)
	if held is Dictionary:
		var workpiece: Workpiece = SaveCodec.workpiece_from_dict(held as Dictionary, content)
		if workpiece != null:
			player.hold(workpiece)
	for entry: Variant in world.get(KEY_DROPPED, []) as Array:
		if not entry is Dictionary:
			continue
		var item_data: Dictionary = entry as Dictionary
		var workpiece: Workpiece = SaveCodec.workpiece_from_dict(item_data.get(KEY_WORKPIECE, {}) as Dictionary, content)
		if workpiece != null:
			player.spawn_dropped_workpiece(
				workpiece,
				SaveCodec.array_to_vector3(item_data.get(KEY_POSITION, []) as Array),
				float(item_data.get(KEY_ROTATION, 0.0))
			)

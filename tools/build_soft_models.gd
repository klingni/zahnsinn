extends SceneTree
## Baut die runden Modelle und speichert sie als Szenen unter scenes/models/.
##
## Aufruf: godot --headless --path . -s tools/build_soft_models.gd
## Ursprung = Bodenmitte, Vorderseite = +Z. Die Formen stehen in tools/soft_models/.

const OUT: String = "res://scenes/models/"


func _initialize() -> void:
	_save(StationModels.intake(), "IntakeModel")
	_save(StationModels.cad(), "CadModel")
	_save(StationModels.milling(), "MillingModel")
	_save(StationModels.finishing(), "FinishingModel")
	_save(StationModels.sintering(), "SinteringModel")
	_save(StationModels.glazing(), "GlazingModel")
	_save(StationModels.shipping(), "ShippingModel")
	_save(StationModels.disinfection(), "DisinfectionModel")
	_save(StationModels.plaster(), "PlasterModel")
	_save(StationModels.plaster_tools(), "PlasterToolsModel")
	_save(StationModels.trimmer(), "TrimmerModel")
	_save(StationModels.model_bench(), "ModelModel")
	_save(StationModels.model_tools(), "ModelToolsModel")
	_save(StationModels.lab_scanner(), "LabScannerModel")
	_save(StationModels.printer(), "PrinterModel")
	_save(StationModels.curing(), "CuringModel")
	_save(RoomModels.window(), "WindowModel", false)
	_save(RoomModels.door(), "DoorModel", false)
	_save(RoomModels.coffee_corner(), "CoffeeCornerModel")
	_save(RoomModels.plant(), "PlantModel")
	_save(RoomModels.shelf(), "ShelfModel")
	_save(RoomModels.clock(), "ClockModel", false)
	_save(RoomModels.bin(), "BinModel")
	_save(RoomModels.ceiling_lamp(), "CeilingLampModel", false)
	_save(RoomModels.station_sign(), "StationSignModel", false)
	_save(RoomModels.order_board(), "OrderBoardModel", false)
	_save(RoomModels.annex_blocker(), "AnnexBlockerModel", false)
	quit()


func _save(builder: SoftMeshBuilder, node_name: String, casts_shadow: bool = true) -> void:
	var file_name: String = node_name.to_snake_case()
	var mesh: ArrayMesh = builder.commit()
	var mesh_path: String = OUT + "meshes/%s.res" % file_name
	ResourceSaver.save(mesh, mesh_path, ResourceSaver.FLAG_COMPRESS)
	var node: Node3D = Node3D.new()
	node.name = node_name
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = "Mesh"
	instance.mesh = load(mesh_path) as ArrayMesh
	if not casts_shadow:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(instance)
	instance.owner = node
	var scene: PackedScene = PackedScene.new()
	scene.pack(node)
	ResourceSaver.save(scene, OUT + file_name + ".tscn")
	var triangles: int = 0
	for i: int in mesh.get_surface_count():
		triangles += mesh.surface_get_array_index_len(i) / 3
	print("%s: %d Dreiecke, %d Oberflächen" % [file_name, triangles, mesh.get_surface_count()])
	node.free()

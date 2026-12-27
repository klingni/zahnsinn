extends SceneTree
## Baut die Modelle im weichen Stil und speichert sie als Szenen.
##
## Aufruf: godot --headless --path . -s tools/build_soft_models.gd
## Ursprung = Bodenmitte der Station, Vorderseite = +Z (wie build_models.py).

const OUT: String = "res://scenes/models/"
const HALF_PI: float = PI * 0.5

const CREAM: Color = Color(1.0, 0.95, 0.84)
const MINT: Color = Color(0.42, 0.76, 0.67)
const MINT_DARK: Color = Color(0.2, 0.5, 0.47)
const GUM: Color = Color(0.95, 0.5, 0.52)
const HONEY: Color = Color(0.9, 0.66, 0.38)
const BRASS: Color = Color(0.98, 0.78, 0.36)
const PETROL: Color = Color(0.13, 0.27, 0.33)
const STEEL: Color = Color(0.78, 0.82, 0.86)
const PLASTER: Color = Color(1.0, 0.93, 0.72)
const SACK: Color = Color(0.93, 0.82, 0.64)
const SACK_YELLOW: Color = Color(1.0, 0.76, 0.25)
const SACK_BLUE: Color = Color(0.4, 0.67, 0.92)
const WHITE: Color = Color(1.0, 0.99, 0.96)
const WATER: Color = Color(0.3, 0.68, 0.95, 0.75)
const GLASS: Color = Color(0.85, 0.95, 1.0, 0.32)
const LED: Color = Color(0.55, 1.0, 0.6)

const BENCH_HEIGHT: float = 0.9


func _initialize() -> void:
	_save(_plaster_bench(), "PlasterModel", "plaster_model")
	_save(_ceiling_lamp(), "CeilingLampModel", "ceiling_lamp_model", false)
	quit()


func _save(builder: SoftMeshBuilder, node_name: String, file_name: String, casts_shadow: bool = true) -> void:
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


static func _at(x: float, y: float, z: float, rotation: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rotation * PI / 180.0), Vector3(x, y, z))


# --- Bauteile ---------------------------------------------------------------

## Laborwerkbank: bauchiger Korpus, dicke Holzplatte, Türen mit Messingknöpfen.
func _bench(b: SoftMeshBuilder, width: float, depth: float, accent: Color) -> void:
	b.contact(Vector2(width - 0.04, depth - 0.02), 0.16, Vector3(0, 0.006, 0), 0.5)
	b.box(Vector3(width - 0.14, 0.12, depth - 0.14), 0.03, _at(0, 0.06, -0.01), PETROL)
	b.box(Vector3(width - 0.05, 0.74, depth - 0.07), 0.05, _at(0, 0.47, -0.015), CREAM, SoftMeshBuilder.MATTE, 3)
	var door_width: float = (width - 0.17) * 0.5
	for side: float in [-1.0, 1.0]:
		var x: float = side * (door_width * 0.5 + 0.012)
		var front: float = depth * 0.5 - 0.045
		b.box(Vector3(door_width, 0.6, 0.05), 0.024, _at(x, 0.46, front), accent, SoftMeshBuilder.GLOSS, 3)
		b.box(Vector3(door_width - 0.13, 0.46, 0.03), 0.006, _at(x, 0.46, front + 0.019), accent.lerp(WHITE, 0.12),
			SoftMeshBuilder.MATTE, 1)
		b.ball(Vector3(0.028, 0.028, 0.024), _at(x - side * (door_width * 0.5 - 0.035), 0.6, front + 0.045), BRASS,
			SoftMeshBuilder.GLOSS)
	b.box(Vector3(width, 0.075, depth), 0.032, _at(0, BENCH_HEIGHT - 0.0375, 0), HONEY, SoftMeshBuilder.WOOD, 3, 0.3)


## Praller Gipssack mit Zipfel und farbigem Etikett.
func _sack(b: SoftMeshBuilder, at: Transform3D, accent: Color) -> void:
	var profile: PackedVector2Array = PackedVector2Array([
		Vector2(0, 0), Vector2(0.075, 0.0), Vector2(0.105, 0.02), Vector2(0.118, 0.07), Vector2(0.112, 0.14),
		Vector2(0.09, 0.19), Vector2(0.05, 0.215), Vector2(0.042, 0.225),
	])
	var flat: Transform3D = at * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.78)), Vector3.ZERO)
	b.lathe(profile, flat, SACK, SoftMeshBuilder.MATTE, 18, 0.3)
	# Oben offen und umgekrempelt, man sieht das Pulver
	b.lathe(PackedVector2Array([Vector2(0.042, 0.222), Vector2(0.07, 0.24), Vector2(0.088, 0.262), Vector2(0.08, 0.272),
		Vector2(0.066, 0.262)]), flat, SACK.lightened(0.18), SoftMeshBuilder.MATTE, 18, 0.0)
	b.ball(Vector3(0.068, 0.028, 0.055), at * _at(0, 0.258, 0), WHITE)
	# Etikett mit aufgesetztem Zahn
	b.ball(Vector3(0.056, 0.056, 0.02), at * _at(0, 0.095, 0.083), accent, SoftMeshBuilder.GLOSS, 18, 0.0)
	b.box(Vector3(0.042, 0.03, 0.014), 0.013, at * _at(0, 0.103, 0.104), WHITE, SoftMeshBuilder.MATTE, 2, 0.0)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.015, 0.034, 0.012), 0.006, at * _at(side * 0.0125, 0.082, 0.103, Vector3(0, 0, side * 8.0)),
			WHITE, SoftMeshBuilder.MATTE, 2, 0.0)


## Rüttler „Rudi“: das Bedienfeld wirkt mit zwei Reglern und Schlitz wie ein Gesicht.
func _vibrator(b: SoftMeshBuilder, at: Transform3D) -> void:
	b.contact(Vector2(0.3, 0.24), 0.05, at.origin + Vector3(0, 0.003, 0), 0.4)
	for x: float in [-0.11, 0.11]:
		for z: float in [-0.08, 0.08]:
			b.cylinder(0.024, 0.02, 0.025, 0.006, at * _at(x, 0, z), PETROL, SoftMeshBuilder.MATTE, 10)
	b.box(Vector3(0.32, 0.13, 0.25), 0.045, at * _at(0, 0.085, 0), GUM, SoftMeshBuilder.GLOSS, 4)
	for side: float in [-1.0, 1.0]:
		var eye: Transform3D = at * _at(side * 0.07, 0.1, 0.118, Vector3(90, 0, 0))
		b.cylinder(0.034, 0.03, 0.018, 0.006, eye, WHITE, SoftMeshBuilder.GLOSS, 18, 0.0)
		b.ball(Vector3(0.014, 0.008, 0.014), eye * _at(side * -0.006, 0.018, 0.004), PETROL, SoftMeshBuilder.GLOSS, 10, 0.0)
	for i: int in 5:
		var t: float = (i - 2) / 2.0
		b.ball(Vector3(0.011, 0.0065, 0.006), at * _at(t * 0.032, 0.052 + t * t * 0.01, 0.123), PETROL,
			SoftMeshBuilder.MATTE, 8, 0.0)
	# Gummiauflage auf vier Federn
	for x: float in [-0.09, 0.09]:
		for z: float in [-0.06, 0.06]:
			b.cylinder(0.016, 0.016, 0.035, 0.004, at * _at(x, 0.145, z), STEEL, SoftMeshBuilder.GLOSS, 10)
	b.box(Vector3(0.28, 0.032, 0.21), 0.015, at * _at(0, 0.19, 0), PETROL.lightened(0.12), SoftMeshBuilder.MATTE, 3)
	# Abdrucklöffel mit rosa Abformung
	b.box(Vector3(0.15, 0.03, 0.12), 0.014, at * _at(-0.01, 0.222, 0), STEEL, SoftMeshBuilder.GLOSS)
	b.box(Vector3(0.13, 0.034, 0.1), 0.016, at * _at(-0.01, 0.243, 0), Color(0.98, 0.66, 0.72))
	b.box(Vector3(0.1, 0.014, 0.034), 0.007, at * _at(0.1, 0.226, 0), STEEL, SoftMeshBuilder.GLOSS)
	for i: int in 7:
		var a: float = PI * (0.5 + i / 6.0)
		b.ball(Vector3(0.012, 0.006, 0.01), at * _at(0.018 + cos(a) * 0.055, 0.26, sin(a) * 0.034), PLASTER,
			SoftMeshBuilder.MATTE, 8, 0.0)


## Vakuum-Anmischgerät: Säule mit Kopf, Becher darunter, Manometer vorn.
func _mixer(b: SoftMeshBuilder, at: Transform3D) -> void:
	b.contact(Vector2(0.2, 0.24), 0.05, at.origin + Vector3(0, 0.003, 0), 0.4)
	b.box(Vector3(0.21, 0.055, 0.25), 0.026, at * _at(0, 0.03, 0), MINT_DARK, SoftMeshBuilder.GLOSS, 3)
	b.box(Vector3(0.13, 0.4, 0.1), 0.045, at * _at(0, 0.23, -0.07), CREAM, SoftMeshBuilder.GLOSS, 3)
	b.box(Vector3(0.2, 0.15, 0.24), 0.06, at * _at(0, 0.42, 0), MINT, SoftMeshBuilder.GLOSS, 4)
	b.cylinder(0.022, 0.022, 0.06, 0.005, at * _at(0, 0.29, 0.04), STEEL, SoftMeshBuilder.GLOSS, 12)
	# Anmischbecher mit Deckel
	b.cylinder(0.062, 0.076, 0.15, 0.014, at * _at(0, 0.058, 0.04), WHITE, SoftMeshBuilder.GLOSS)
	b.cylinder(0.082, 0.078, 0.028, 0.01, at * _at(0, 0.2, 0.04), GUM, SoftMeshBuilder.GLOSS)
	# Manometer
	var dial: Transform3D = at * _at(0, 0.425, 0.115, Vector3(90, 0, 0))
	b.cylinder(0.056, 0.052, 0.02, 0.007, dial, BRASS, SoftMeshBuilder.GLOSS, 20, 0.0)
	b.cylinder(0.043, 0.043, 0.006, 0.002, dial * _at(0, 0.017, 0), WHITE, SoftMeshBuilder.MATTE, 20, 0.0)
	b.box(Vector3(0.006, 0.004, 0.036), 0.002, dial * _at(0.008, 0.024, -0.009, Vector3(0, -38, 0)), GUM,
		SoftMeshBuilder.MATTE, 1, 0.0)
	b.ball(Vector3(0.008, 0.006, 0.008), dial * _at(0, 0.024, 0), PETROL, SoftMeshBuilder.MATTE, 8, 0.0)


## Digitale Waage mit grünem Gummibecher, darin Pulver und Spatel.
func _scale(b: SoftMeshBuilder, at: Transform3D) -> void:
	b.contact(Vector2(0.18, 0.18), 0.04, at.origin + Vector3(0, 0.003, 0), 0.4)
	b.box(Vector3(0.2, 0.045, 0.2), 0.02, at * _at(0, 0.024, 0), CREAM, SoftMeshBuilder.GLOSS, 3)
	b.box(Vector3(0.1, 0.026, 0.012), 0.005, at * _at(0, 0.024, 0.098), PETROL, SoftMeshBuilder.GLOSS, 1)
	for i: int in 3:
		b.box(Vector3(0.016, 0.014, 0.004), 0.002, at * _at(-0.026 + i * 0.026, 0.024, 0.105), LED,
			SoftMeshBuilder.GLOW, 1, 0.0)
	b.cylinder(0.078, 0.078, 0.012, 0.004, at * _at(0, 0.046, -0.012), STEEL, SoftMeshBuilder.GLOSS)
	b.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0.0), Vector2(0.048, 0.01), Vector2(0.07, 0.045),
		Vector2(0.082, 0.085), Vector2(0.086, 0.092), Vector2(0.079, 0.094), Vector2(0.074, 0.085), Vector2(0.066, 0.06)]),
		at * _at(0, 0.058, -0.012), Color(0.45, 0.8, 0.5), SoftMeshBuilder.GLOSS)
	b.ball(Vector3(0.069, 0.026, 0.069), at * _at(0, 0.125, -0.012), WHITE)
	b.box(Vector3(0.02, 0.17, 0.01), 0.005, at * _at(0.042, 0.19, -0.03, Vector3(-12, 0, -24)), HONEY, SoftMeshBuilder.WOOD)


func _measuring_cylinder(b: SoftMeshBuilder, at: Transform3D) -> void:
	b.contact(Vector2(0.08, 0.08), 0.03, at.origin + Vector3(0, 0.003, 0), 0.35)
	b.cylinder(0.046, 0.042, 0.016, 0.006, at, WHITE, SoftMeshBuilder.GLOSS, 6)
	b.cylinder(0.025, 0.025, 0.13, 0.004, at * _at(0, 0.017, 0), WATER, SoftMeshBuilder.GLASS, 14)
	b.cylinder(0.031, 0.031, 0.24, 0.006, at * _at(0, 0.014, 0), GLASS, SoftMeshBuilder.GLASS, 14)
	for i: int in 5:
		b.box(Vector3(0.018 if i % 2 == 0 else 0.011, 0.003, 0.002), 0.001, at * _at(0, 0.06 + i * 0.035, 0.032), PETROL,
			SoftMeshBuilder.MATTE, 1, 0.0)


# --- Modelle ----------------------------------------------------------------

func _plaster_bench() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	_bench(b, 1.2, 0.7, MINT)
	# Vorn links bleibt frei: Dort liegen die Werkstücke (SlotAnchor).
	for spot: Vector2 in [Vector2(-0.45, -0.2), Vector2(-0.19, -0.21)]:
		b.contact(Vector2(0.18, 0.14), 0.05, Vector3(spot.x, BENCH_HEIGHT + 0.003, spot.y), 0.4)
	_sack(b, _at(-0.45, BENCH_HEIGHT, -0.2, Vector3(0, 12, 0)), SACK_YELLOW)
	_sack(b, _at(-0.19, BENCH_HEIGHT, -0.21, Vector3(0, -8, 0)).scaled_local(Vector3.ONE * 0.88), SACK_BLUE)
	_measuring_cylinder(b, _at(-0.03, BENCH_HEIGHT, -0.2))
	_mixer(b, _at(0.47, BENCH_HEIGHT, -0.19, Vector3(0, -8, 0)))
	_vibrator(b, _at(0.19, BENCH_HEIGHT, -0.14, Vector3(0, -4, 0)))
	_scale(b, _at(0.45, BENCH_HEIGHT, 0.17, Vector3(0, -10, 0)))
	# Gipskleckse: ohne die ist es kein Gipsplatz
	for blob: Vector3 in [Vector3(0.24, 0.021, 0.16), Vector3(0.29, 0.013, 0.2), Vector3(-0.05, 0.018, 0.27),
			Vector3(-0.33, 0.012, -0.05)]:
		b.ball(Vector3(blob.y, 0.005, blob.y * 0.8), _at(blob.x, BENCH_HEIGHT, blob.z), PLASTER, SoftMeshBuilder.MATTE, 10, 0.0)
	return b


## Hängelampe: runder Schirm mit leuchtender Unterseite. Ursprung = Decke.
func _ceiling_lamp() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.cylinder(0.07, 0.08, 0.03, 0.01, _at(0, -0.03, 0), WHITE)
	b.cylinder(0.01, 0.01, 0.3, 0.002, _at(0, -0.32, 0), PETROL, SoftMeshBuilder.MATTE, 8)
	b.lathe(PackedVector2Array([Vector2(0.31, -0.54), Vector2(0.325, -0.53), Vector2(0.315, -0.5), Vector2(0.24, -0.41),
		Vector2(0.12, -0.345), Vector2(0.05, -0.32), Vector2(0, -0.315)]), Transform3D.IDENTITY, MINT, SoftMeshBuilder.GLOSS, 24)
	b.ball(Vector3(0.29, 0.045, 0.29), _at(0, -0.525, 0), Color(1.0, 0.95, 0.8), SoftMeshBuilder.GLOW, 20, 0.0)
	return b

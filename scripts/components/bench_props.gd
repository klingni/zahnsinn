class_name BenchProps
extends RefCounted
## Bewegliche Werkzeuge der Arbeitsansicht (Messzylinder, Wasserkanne, Waage,
## Schaufel …). Ursprung ist jeweils die Bodenmitte, wenn nichts anderes steht.

const MATTE: StringName = SoftMeshBuilder.MATTE
const GLOSS: StringName = SoftMeshBuilder.GLOSS
const CREAM: Color = Color(1.0, 0.95, 0.84)
const WHITE: Color = Color(1.0, 0.99, 0.96)
const PETROL: Color = Color(0.13, 0.27, 0.33)
const STEEL: Color = Color(0.78, 0.82, 0.86)
const MINT: Color = Color(0.42, 0.76, 0.67)
const GUM: Color = Color(0.95, 0.5, 0.52)
const RING: Color = Color(0.93, 0.27, 0.3)
const HONEY: Color = Color(0.9, 0.66, 0.38)
const GLASS: Color = Color(0.85, 0.95, 1.0, 0.26)
const WATER: Color = Color(0.36, 0.7, 0.95)

const CYLINDER_RADIUS: float = 0.034
## Skala: 0 ml liegt auf dieser Höhe, der Endwert um `SCALE_HEIGHT` darüber.
const SCALE_ZERO_Y: float = 0.022
const SCALE_HEIGHT: float = 0.28
const SCALE_NUMBER_STEP: int = 5
## Zahlen stehen vor dem Ring, damit er keine verdeckt.
const NUMBER_OFFSET: float = 0.006
## Teilstriche des Messzylinders.
const SCALE_TICKS: int = 50
const TUB_RADIUS: float = 0.088
const TUB_POWDER_Y: float = 0.112
## Oberkante des Wägetellers.
const SCALE_PLATE_Y: float = 0.062
const DISH_RADIUS: float = 0.088
const SCOOP_HANDLE_Z: float = 0.185
const SCOOP_HANDLE_RADIUS: float = 0.0135
## Henkel der Kanne relativ zum Ausguss.
const PITCHER_HANDLE: Vector3 = Vector3(0.198, -0.062, 0.0)
const PITCHER_HANDLE_RADIUS: float = 0.011


static func _at(x: float, y: float, z: float, rotation_degrees: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rotation_degrees * PI / 180.0), Vector3(x, y, z))


static func instance(b: SoftMeshBuilder) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = b.commit()
	return node


## Messzylinder mit Skala bis `capacity_ml` und rotem Ring auf der Sollmenge.
static func measuring_cylinder(capacity_ml: float, target_ml: float) -> Node3D:
	var root: Node3D = Node3D.new()
	var marks: SoftMeshBuilder = SoftMeshBuilder.new()
	marks.contact(Vector2(0.09, 0.09), 0.04, Vector3(0, 0.003, 0), 0.4)
	marks.cylinder(0.054, 0.048, 0.018, 0.007, Transform3D.IDENTITY, WHITE, GLOSS, 6)
	for i: int in range(2, SCALE_TICKS + 1):
		var y: float = get_scale_y(capacity_ml * i / SCALE_TICKS, capacity_ml)
		var width: float = 0.022 if i % 10 == 0 else (0.016 if i % 5 == 0 else 0.009)
		var thickness: float = 0.0016 if i % 5 == 0 else 0.001
		marks.box(Vector3(width, thickness, 0.001), 0.0004, _at(-0.018 + width * 0.5, y, CYLINDER_RADIUS + 0.0006), PETROL, MATTE, 1, 0.0)
	_add_ring(marks, get_scale_y(target_ml, capacity_ml))
	root.add_child(instance(marks))
	var glass: SoftMeshBuilder = SoftMeshBuilder.new()
	glass.lathe(PackedVector2Array([Vector2(CYLINDER_RADIUS, 0.016), Vector2(CYLINDER_RADIUS, 0.315), Vector2(CYLINDER_RADIUS + 0.004, 0.325),
		Vector2(CYLINDER_RADIUS + 0.003, 0.33)]), Transform3D.IDENTITY, GLASS, SoftMeshBuilder.GLASS, 24, 0.0)
	root.add_child(instance(glass))
	for i: int in range(1, SCALE_NUMBER_STEP + 1):
		var ml: float = capacity_ml * i / SCALE_NUMBER_STEP
		var number: Label3D = make_label(str(roundi(ml)), 44, 0.00034, PETROL)
		number.position = Vector3(0.017, get_scale_y(ml, capacity_ml), CYLINDER_RADIUS + NUMBER_OFFSET)
		root.add_child(number)
	return root


static func get_scale_y(ml: float, capacity_ml: float) -> float:
	return SCALE_ZERO_Y + SCALE_HEIGHT * ml / capacity_ml


static func _add_ring(b: SoftMeshBuilder, y: float) -> void:
	var ring: PackedVector3Array = PackedVector3Array()
	for i: int in 25:
		ring.append(Vector3(cos(TAU * i / 24), 0.0, sin(TAU * i / 24)) * (CYLINDER_RADIUS + 0.002))
	b.tube(ring, 0.0032, _at(0, y, 0), RING, GLOSS, 6)


## Schrift direkt am Gegenstand, unbeleuchtet.
static func make_label(text: String, font_size: int, pixel_size: float, color: Color) -> Label3D:
	var label: Label3D = Label3D.new()
	label.text = text
	label.font = preload("res://scenes/ui/font_bold.tres")
	label.font_size = font_size
	label.pixel_size = pixel_size
	label.modulate = color
	label.outline_size = 0
	label.render_priority = 1
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label


## Säule mit Höhe 1 (wird passend gestreckt), z. B. Wasser oder Strahl.
static func unit_column(radius: float, color: Color) -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.cylinder(radius, radius, 1.0, 0.0005, Transform3D.IDENTITY, color, GLOSS, 24, 0.0)
	return instance(b)


## Emaillekanne; Ursprung = Ausguss, Henkel zeigt nach +X.
static func pitcher() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var body: Transform3D = _at(0.09, -0.135, 0)
	b.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.062, 0.012), Vector2(0.068, 0.045), Vector2(0.06, 0.095),
		Vector2(0.052, 0.12), Vector2(0.058, 0.135), Vector2(0.053, 0.137), Vector2(0.047, 0.12), Vector2(0.05, 0.06)]), body, CREAM, GLOSS, 24)
	b.cylinder(0.0685, 0.0685, 0.012, 0.004, body * _at(0, 0.04, 0), MINT, GLOSS, 24, 0.0)
	b.cylinder(0.046, 0.046, 0.006, 0.001, body * _at(0, 0.108, 0), WATER, GLOSS, 20, 0.0)
	b.box(Vector3(0.05, 0.011, 0.034), 0.005, _at(0.02, -0.006, 0, Vector3(0, 0, 8)), CREAM, GLOSS)
	b.tube(PackedVector3Array([Vector3(0.143, -0.015, 0), Vector3(0.175, -0.012, 0), Vector3(0.195, -0.028, 0), Vector3(0.198, -0.062, 0),
		Vector3(0.193, -0.095, 0), Vector3(0.17, -0.112, 0), Vector3(0.15, -0.106, 0)]), PITCHER_HANDLE_RADIUS, Transform3D.IDENTITY, MINT, GLOSS, 10)
	return instance(b)


## Vorratseimer mit Gipspulver in der Farbe der Gipsart.
static func powder_tub(powder: Color, accent: Color) -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(0.15, 0.15), 0.06, Vector3(0, 0.003, 0), 0.4)
	b.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.079, 0.01), Vector2(TUB_RADIUS, 0.125), Vector2(TUB_RADIUS + 0.006, 0.132),
		Vector2(TUB_RADIUS + 0.004, 0.14), Vector2(TUB_RADIUS - 0.005, 0.139), Vector2(TUB_RADIUS - 0.007, 0.1)]), Transform3D.IDENTITY, WHITE, GLOSS, 28)
	b.cylinder(0.0825, 0.087, 0.05, 0.004, _at(0, 0.036, 0), accent, GLOSS, 28, 0.1)
	b.ball(Vector3(TUB_RADIUS - 0.007, 0.018, TUB_RADIUS - 0.007), _at(0, TUB_POWDER_Y - 0.006, 0), powder, MATTE, 20, 0.0)
	return instance(b)


## Digitalwaage mit schrägem Anzeigefeld; die Zahl setzt das Minispiel darauf.
static func digital_scale() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(0.22, 0.24), 0.05, Vector3(0, 0.003, 0.02), 0.4)
	b.box(Vector3(0.24, 0.046, 0.26), 0.02, _at(0, 0.024, 0.025), CREAM, GLOSS, 3)
	b.box(Vector3(0.17, 0.056, 0.016), 0.007, get_display_transform(), PETROL, GLOSS)
	b.cylinder(0.098, 0.098, 0.014, 0.005, _at(0, SCALE_PLATE_Y - 0.014, -0.012), STEEL, GLOSS, 26)
	return instance(b)


static func get_display_transform() -> Transform3D:
	return _at(0, 0.058, 0.13, Vector3(-50, 0, 0))


## Flache Wägeschale.
static func dish() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.056, 0), Vector2(0.068, 0.008), Vector2(DISH_RADIUS, 0.04), Vector2(DISH_RADIUS + 0.003, 0.045),
		Vector2(DISH_RADIUS - 0.002, 0.047), Vector2(0.066, 0.014), Vector2(0, 0.008)]), Transform3D.IDENTITY, GUM, GLOSS, 28, 0.1)
	return instance(b)


## Pulverhaufen mit Radius und Höhe 1.
static func heap(color: Color) -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.lathe(PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.86, 0.16), Vector2(0.62, 0.45), Vector2(0.36, 0.77), Vector2(0.16, 0.95), Vector2(0, 1.0)]),
		Transform3D.IDENTITY, color, MATTE, 22, 0.12)
	return instance(b)


## Schaufel; Ursprung = vordere Kante, Griff zeigt nach +Z.
static func scoop() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.box(Vector3(0.062, 0.006, 0.105), 0.003, _at(0, 0, 0.052), STEEL, GLOSS, 1)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.006, 0.036, 0.1), 0.003, _at(side * 0.033, 0.015, 0.057, Vector3(0, 0, side * -14)), STEEL, GLOSS, 1)
	b.box(Vector3(0.066, 0.038, 0.007), 0.003, _at(0, 0.016, 0.106), STEEL, GLOSS, 1)
	b.cylinder(0.01, SCOOP_HANDLE_RADIUS, 0.14, 0.005, _at(0, 0.02, 0.106, Vector3(90, 0, 0)), HONEY, SoftMeshBuilder.WOOD, 12)
	return instance(b)


## Rieselndes Pulver.
static func powder_particles(color: Color) -> CPUParticles3D:
	var grain: SoftMeshBuilder = SoftMeshBuilder.new()
	grain.ball(Vector3.ONE * 0.0032, Transform3D.IDENTITY, color, MATTE, 6, 0.0)
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.mesh = grain.commit()
	particles.emitting = false
	particles.amount = 40
	particles.lifetime = 0.2
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(0.014, 0.001, 0.014)
	particles.direction = Vector3.DOWN
	particles.spread = 8.0
	particles.initial_velocity_min = 0.08
	particles.initial_velocity_max = 0.2
	particles.gravity = Vector3(0, -3.2, 0)
	return particles

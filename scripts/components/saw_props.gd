class_name SawProps
extends RefCounted
## Bewegliche Teile für das Sägemodell: Sockelplatte, Pins, Pinbohrgerät,
## Bügelsäge und Handstück. Die Zahnbogenform kommt von `PlasterProps`.
## Ursprung = Bodenmitte, wenn nichts anderes dabeisteht.

const MATTE: StringName = SoftMeshBuilder.MATTE
const GLOSS: StringName = SoftMeshBuilder.GLOSS
const PLATE_COLOR: Color = Color(0.36, 0.63, 0.66)
const PLATE_IMPRINT: Color = Color(0.66, 0.85, 0.83)
const PLATE_IMPRINT_DIE: Color = Color(0.98, 0.5, 0.56)
const HOLE_COLOR: Color = Color(0.07, 0.16, 0.2)
const LASER: Color = Color(1.0, 0.12, 0.16)
const TARGET: Color = Color(1.0, 0.86, 0.35)
const BRASS: Color = Color(0.95, 0.75, 0.32)
const CARAMEL: Color = Color(0.82, 0.55, 0.36)

const PLATE_SIZE: Vector3 = Vector3(0.164, 0.014, 0.142)
## Der Zahnbogen ist nach vorn verschoben, die Platte liegt mittig darunter.
const PLATE_CENTER_Z: float = 0.013
const PLATE_TOP: float = 0.014
const PIN_RADIUS: float = 0.0021
const PIN_HEAD_RADIUS: float = 0.0031
## Vom Pin steckt `PIN_SEAT` in der Platte, der Rest ragt in den Gips.
const PIN_LENGTH: float = 0.024
const PIN_SEAT: float = 0.011
const HOLE_RADIUS: float = 0.0032

const PLATE_GRIP_RADIUS: float = 0.011
const PLATE_GRIP_X: float = 0.088
## Weit vorn gefasst, damit die hinteren Zähne frei bleiben.
const PLATE_GRIP_Z: float = 0.036

const BLOCK_SIZE: Vector3 = Vector3(0.3, 0.05, 0.24)
const DRILL_TABLE_Y: float = 0.045
## Tiefster Punkt des Bohrkopfs über dem Tisch, wenn die Spindel oben ist.
const DRILL_TIP_UP: float = 0.04
const DRILL_HANDLE_RADIUS: float = 0.011
## Bügelsäge: Ursprung = Mitte des Sägeblatts, Griff nach +Z.
const SAW_HALF_LENGTH: float = 0.09
const SAW_BOW: float = 0.066
const SAW_GRIP_Z: float = 0.155
const SAW_GRIP_RADIUS: float = 0.013
## Handstück: Ursprung = Fräserspitze, Griff entlang +Y.
const HANDPIECE_GRIP_Y: float = 0.115
const HANDPIECE_GRIP_RADIUS: float = 0.0115
const BUR_RADIUS: float = 0.0032


static func _at(x: float, y: float, z: float, rotation_degrees: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rotation_degrees * PI / 180.0), Vector3(x, y, z))


## Hand, die die Platte am Rand hält: Finger darunter, Daumen obenauf.
static func plate_hand(side: BenchHand.HandSide) -> BenchHand:
	var hand: BenchHand = BenchHand.create(side, PLATE_GRIP_RADIUS)
	var direction: float = 1.0 if side == BenchHand.HandSide.RIGHT else -1.0
	hand.position = Vector3(direction * PLATE_GRIP_X, PLATE_TOP * 0.5, PLATE_CENTER_Z + PLATE_GRIP_Z)
	hand.rotation.x = -PI * 0.5
	return hand


## Punkt auf der Plattenoberseite zu einer Bogenlage.
static func get_plate_point(t: float) -> Vector2:
	var point: Vector3 = PlasterProps.get_arch_point(t)
	return Vector2(point.x, point.z)


static func to_plate(point: Vector2, y: float = PLATE_TOP) -> Vector3:
	return Vector3(point.x, y, point.y)


static func arch_path(from_t: float, to_t: float, y: float = 0.0, steps: int = 24) -> PackedVector3Array:
	var path: PackedVector3Array = PackedVector3Array()
	var count: int = maxi(roundi(steps * (to_t - from_t)), 2)
	for i: int in count + 1:
		path.append(PlasterProps.get_arch_point(lerpf(from_t, to_t, float(i) / count), y))
	return path


## Sockelplatte; mit `with_imprint` liegt das Lichtbild der Abformung darauf.
static func plate(with_imprint: bool) -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(PLATE_SIZE.x, PLATE_SIZE.z), 0.03, Vector3(0, 0.002, PLATE_CENTER_Z), 0.4)
	b.box(PLATE_SIZE, 0.006, _at(0, PLATE_TOP * 0.5, PLATE_CENTER_Z), PLATE_COLOR, MATTE, 2)
	if with_imprint:
		for i: int in SawModelRules.TOOTH_COUNT:
			var t: float = (i + 0.5) / SawModelRules.TOOTH_COUNT
			var spot: Transform3D = tooth_transform(t, PLATE_TOP)
			var size: Vector3 = tooth_size(i)
			b.box(Vector3(size.x, 0.0008, size.z), 0.0003, spot, PLATE_IMPRINT if i != SawModelRules.DIE_TOOTH else PLATE_IMPRINT_DIE, MATTE, 1, 0.0)
		for cut: float in SawModelRules.get_cuts():
			b.box(Vector3(0.0009, 0.0012, 0.036), 0.0003, tooth_transform(cut, PLATE_TOP), BenchProps.WHITE, MATTE, 1, 0.0)
	return BenchProps.instance(b)


## Lage am Zahnbogen: X entlang des Bogens, Z zeigt nach außen.
static func tooth_transform(t: float, y: float) -> Transform3D:
	var angle: float = lerpf(PlasterProps.ARCH_START, PlasterProps.ARCH_END, t)
	var along: Vector3 = Vector3(-sin(angle), 0.0, cos(angle))
	var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
	return Transform3D(Basis(-along, Vector3.UP, outward), PlasterProps.get_arch_point(t, y))


## Molaren hinten, schmale Schneidezähne vorn (Breite, Höhe, Tiefe).
static func tooth_size(index: int) -> Vector3:
	var from_back: int = mini(index, SawModelRules.TOOTH_COUNT - 1 - index)
	if from_back <= 1:
		return Vector3(0.0152, 0.012, 0.0162)
	if from_back <= 3:
		return Vector3(0.0142, 0.0125, 0.0135)
	return Vector3(0.0136, 0.0145, 0.0085 if from_back == 4 else 0.0068)


## Ein Pin; Ursprung = untere Spitze, der dickere Kopf ragt in den Gips.
static func add_pin(b: SoftMeshBuilder, at: Transform3D) -> void:
	b.cylinder(PIN_RADIUS * 0.8, PIN_RADIUS, PIN_SEAT, 0.0006, at, BRASS, GLOSS, 10, 0.0)
	b.cylinder(PIN_HEAD_RADIUS, PIN_HEAD_RADIUS * 0.9, PIN_LENGTH - PIN_SEAT, 0.0008, at * _at(0, PIN_SEAT, 0), BRASS, GLOSS, 10, 0.0)
	b.cylinder(PIN_HEAD_RADIUS * 1.2, PIN_HEAD_RADIUS * 1.2, 0.002, 0.0006, at * _at(0, PIN_SEAT + 0.006, 0), BRASS.darkened(0.15), GLOSS, 10, 0.0)


static func pin() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	add_pin(b, Transform3D.IDENTITY)
	return BenchProps.instance(b)


## Platte mit allen Pins an ihrem Platz.
static func pinned_plate() -> Node3D:
	var root: Node3D = Node3D.new()
	root.add_child(plate(false))
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	for t: float in SawModelRules.get_pin_positions():
		add_pin(b, Transform3D(Basis.IDENTITY, to_plate(get_plate_point(t), PLATE_TOP - PIN_SEAT)))
	root.add_child(BenchProps.instance(b))
	return root


static func hole() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.cylinder(HOLE_RADIUS, HOLE_RADIUS, 0.0013, 0.0003, Transform3D.IDENTITY, HOLE_COLOR, MATTE, 14, 0.0)
	return BenchProps.instance(b)


## Leuchtender Ring: hier soll das nächste Loch hin.
static func target_ring() -> MeshInstance3D:
	var path: PackedVector3Array = PackedVector3Array()
	for i: int in 17:
		path.append(Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * 0.0046)
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.tube(path, 0.0011, _at(0, 0.0013, 0), TARGET, SoftMeshBuilder.GLOW, 6)
	return BenchProps.instance(b)


static func laser_dot() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.cylinder(0.0017, 0.0017, 0.001, 0.0002, Transform3D.IDENTITY, LASER, SoftMeshBuilder.GLOW, 12, 0.0)
	return BenchProps.instance(b)


## Pinbohrgerät ohne Spindel; der Bohrer arbeitet über x = z = 0.
static func pin_drill() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(0.32, 0.32), 0.05, Vector3(0, 0.003, -0.02), 0.4)
	b.box(Vector3(0.32, DRILL_TABLE_Y, 0.32), 0.018, _at(0, DRILL_TABLE_Y * 0.5, -0.02), BenchProps.CREAM, GLOSS, 3)
	b.box(Vector3(0.27, 0.004, 0.25), 0.0015, _at(0, DRILL_TABLE_Y - 0.0008, 0.0), BenchProps.STEEL, GLOSS, 1, 0.0)
	b.box(Vector3(0.075, 0.33, 0.06), 0.026, _at(0, 0.17, -0.19), BenchProps.CREAM, GLOSS, 3)
	b.box(Vector3(0.095, 0.085, 0.24), 0.034, _at(0, 0.3, -0.1), CARAMEL, GLOSS, 3)
	b.ball(Vector3(0.008, 0.008, 0.005), _at(0.03, 0.31, 0.017), Color(0.55, 1.0, 0.6), SoftMeshBuilder.GLOW, 8, 0.0)
	return BenchProps.instance(b)


## Spindel mit Bohrer; Ursprung = Bohrerspitze.
static func drill_spindle() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.cylinder(0.0014, 0.0024, 0.05, 0.0004, Transform3D.IDENTITY, BRASS, GLOSS, 8, 0.0)
	b.cylinder(0.009, 0.016, 0.035, 0.004, _at(0, 0.045, 0), BenchProps.STEEL, GLOSS, 14)
	b.cylinder(0.016, 0.016, 0.16, 0.003, _at(0, 0.078, 0), BenchProps.STEEL, GLOSS, 14, 0.0)
	return BenchProps.instance(b)


## Rote Lichtlinie: Hier setzt die Säge an. Ursprung = Oberkante des Gipssockels, Z nach außen.
static func cut_guide(height: float, half_depth: float) -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.box(Vector3(0.0007, height, 0.0006), 0.0001, _at(0, -height * 0.5, half_depth), LASER, SoftMeshBuilder.GLOW, 1, 0.0)
	b.box(Vector3(0.0007, 0.0006, half_depth * 2.0), 0.0001, Transform3D.IDENTITY, LASER, SoftMeshBuilder.GLOW, 1, 0.0)
	return BenchProps.instance(b)


## Schale mit Pins neben der Platte.
static func pin_dish() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(0.09, 0.09), 0.03, Vector3(0, 0.002, 0), 0.4)
	b.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.044, 0.016), Vector2(0.041, 0.017), Vector2(0.032, 0.005), Vector2(0, 0.004)]),
		Transform3D.IDENTITY, BenchProps.GUM, GLOSS, 22)
	for i: int in 9:
		add_pin(b, _at(-0.012 + (i % 3) * 0.011, 0.008 + (i / 3) * 0.004, 0.012 - (i % 2) * 0.006, Vector3(82, i * 47.0, 0)))
	return BenchProps.instance(b)


## Haltegriff, in dem der Pin steckt; Ursprung = Oberkante des Pins, Griff nach +Y.
static func pin_holder() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.cylinder(0.0042, 0.006, 0.045, 0.001, _at(0, -0.004, 0), BenchProps.STEEL, GLOSS, 12, 0.0)
	b.cylinder(0.009, DRILL_HANDLE_RADIUS, 0.11, 0.004, _at(0, 0.04, 0), BenchProps.HONEY, SoftMeshBuilder.WOOD, 14)
	return BenchProps.instance(b)


## Auflageblock, auf dem gesägt wird.
static func saw_block() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(BLOCK_SIZE.x, BLOCK_SIZE.z), 0.05, Vector3(0, 0.003, 0), 0.4)
	b.box(BLOCK_SIZE, 0.018, _at(0, BLOCK_SIZE.y * 0.5, 0), BenchProps.STEEL, GLOSS, 3)
	return BenchProps.instance(b)


static func bow_saw() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.box(Vector3(0.0009, 0.007, SAW_HALF_LENGTH * 2.0), 0.0002, _at(0, 0.0035, 0), BenchProps.STEEL, GLOSS, 1, 0.0)
	b.tube(PackedVector3Array([Vector3(0, 0.004, -SAW_HALF_LENGTH), Vector3(0, SAW_BOW * 0.8, -SAW_HALF_LENGTH - 0.002), Vector3(0, SAW_BOW, -SAW_HALF_LENGTH + 0.016),
		Vector3(0, SAW_BOW, SAW_HALF_LENGTH - 0.016), Vector3(0, SAW_BOW * 0.8, SAW_HALF_LENGTH + 0.002), Vector3(0, 0.004, SAW_HALF_LENGTH)]),
		0.0045, Transform3D.IDENTITY, Color(0.91, 0.32, 0.25), GLOSS, 8)
	b.cylinder(0.009, SAW_GRIP_RADIUS, 0.12, 0.004, _at(0, 0.006, SAW_HALF_LENGTH + 0.002, Vector3(90, 0, 0)), BenchProps.HONEY, SoftMeshBuilder.WOOD, 14)
	return BenchProps.instance(b)


## Technikhandstück mit Fräser zum Freilegen.
static func handpiece() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.ball(Vector3(BUR_RADIUS, 0.006, BUR_RADIUS), _at(0, 0.004, 0), BRASS, GLOSS, 12, 0.0)
	b.cylinder(0.0013, 0.0013, 0.03, 0.0003, _at(0, 0.008, 0), BenchProps.STEEL, GLOSS, 8, 0.0)
	b.cylinder(0.0055, 0.0095, 0.035, 0.002, _at(0, 0.034, 0), BenchProps.STEEL, GLOSS, 14, 0.0)
	b.cylinder(0.0102, HANDPIECE_GRIP_RADIUS, 0.13, 0.003, _at(0, 0.066, 0), BenchProps.WHITE, GLOSS, 16, 0.0)
	b.cylinder(0.0118, 0.0118, 0.008, 0.002, _at(0, 0.072, 0), BenchProps.MINT, GLOSS, 16, 0.0)
	return BenchProps.instance(b)

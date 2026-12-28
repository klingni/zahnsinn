class_name PlasterProps
extends RefCounted
## Bewegliche Teile zum Anmischen und Ausgießen (Anmischbecher, Deckel mit
## Rührer, Spatel, Abdrucklöffel …). Ursprung = Bodenmitte, wenn nichts
## anderes dabeisteht.

const MATTE: StringName = SoftMeshBuilder.MATTE
const GLOSS: StringName = SoftMeshBuilder.GLOSS
const IMPRESSION: Color = Color(0.98, 0.66, 0.72)
const IMPRINT: Color = Color(0.84, 0.44, 0.52)
const DIAL_GREEN: Color = Color(0.3, 0.78, 0.5)

const CUP_HEIGHT: float = 0.15
## Innenradius des Bechers am Boden und am Rand.
const CUP_INNER_BOTTOM: float = 0.056
const CUP_INNER_TOP: float = 0.07
const CUP_FLOOR_Y: float = 0.01
const CUP_GRIP_RADIUS: float = 0.071
## Spatel: Ursprung = Spitze, Griff zeigt nach +Z.
const SPATULA_GRIP_Z: float = 0.175
const SPATULA_GRIP_RADIUS: float = 0.012

## Abdrucklöffel: Der Zahnbogen läuft von hinten rechts über vorn nach hinten links.
const ARCH_START: float = -0.2 * PI
const ARCH_END: float = 1.2 * PI
const ARCH_RADII: Vector2 = Vector2(0.052, 0.058)
const CHANNEL_HALF: float = 0.017
const TRAY_FLOOR_Y: float = 0.022
const TRAY_RIM_Y: float = 0.047
const TRAY_GRIP_Z: float = 0.15
const TRAY_GRIP_RADIUS: float = 0.012
const IMPRINT_COUNT: int = 14
const ARCH_STEPS: int = 26


static func _at(x: float, y: float, z: float, rotation_degrees: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rotation_degrees * PI / 180.0), Vector3(x, y, z))


## Anmischbecher, innen hohl.
static func mixing_cup() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(0.13, 0.13), 0.05, Vector3(0, 0.003, 0), 0.4)
	b.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.056, 0), Vector2(0.062, 0.008), Vector2(0.075, CUP_HEIGHT - 0.006),
		Vector2(0.076, CUP_HEIGHT), Vector2(CUP_INNER_TOP, CUP_HEIGHT), Vector2(CUP_INNER_BOTTOM, CUP_FLOOR_Y + 0.004),
		Vector2(0, CUP_FLOOR_Y)]), Transform3D.IDENTITY, BenchProps.WHITE, GLOSS, 28)
	b.lathe(PackedVector2Array([Vector2(0.071, 0.1), Vector2(0.0733, 0.101), Vector2(0.0755, 0.121), Vector2(0.073, 0.122)]),
		Transform3D.IDENTITY, BenchProps.MINT, GLOSS, 28, 0.0)
	return BenchProps.instance(b)


## Innenradius des Bechers in dieser Höhe.
static func get_cup_radius(y: float) -> float:
	return lerpf(CUP_INNER_BOTTOM, CUP_INNER_TOP, clampf(y / CUP_HEIGHT, 0.0, 1.0))


## Deckel mit Antriebswelle; Ursprung = Becherrand.
static func cup_lid() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.cylinder(0.08, 0.077, 0.028, 0.01, _at(0, -0.008, 0), BenchProps.GUM, GLOSS, 24)
	b.cylinder(0.022, 0.022, 0.06, 0.005, _at(0, 0.018, 0), BenchProps.STEEL, GLOSS, 12)
	return BenchProps.instance(b)


## Mitnehmer auf der Welle: macht die Drehung sichtbar.
static func drive_fork() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.box(Vector3(0.085, 0.012, 0.016), 0.005, _at(0, 0.034, 0), BenchProps.PETROL, GLOSS, 1)
	return BenchProps.instance(b)


## Zeiger des Manometers; Ursprung = Achse, zeigt nach −Z.
static func gauge_needle() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.box(Vector3(0.006, 0.004, 0.036), 0.002, _at(0, 0, -0.014), BenchProps.RING, MATTE, 1, 0.0)
	b.ball(Vector3(0.008, 0.006, 0.008), Transform3D.IDENTITY, BenchProps.PETROL, MATTE, 8, 0.0)
	return BenchProps.instance(b)


## Grüner Bereich des Manometers zwischen zwei Zeigerstellungen (Bogenmaß).
static func gauge_zone(from_angle: float, to_angle: float) -> MeshInstance3D:
	var path: PackedVector3Array = PackedVector3Array()
	for i: int in 9:
		var angle: float = lerpf(from_angle, to_angle, i / 8.0)
		path.append(Vector3(-sin(angle), 0, -cos(angle)) * 0.037)
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.tube(path, 0.003, Transform3D.IDENTITY, DIAL_GREEN, MATTE, 6)
	return BenchProps.instance(b)


## Kleine Digitaluhr, Anzeige nach +Z.
static func timer_display() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.box(Vector3(0.15, 0.066, 0.05), 0.018, _at(0, 0.033, 0), BenchProps.CREAM, GLOSS, 3)
	b.box(Vector3(0.124, 0.046, 0.008), 0.004, _at(0, 0.033, 0.024), BenchProps.PETROL, GLOSS, 1)
	return BenchProps.instance(b)


static func spatula() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.box(Vector3(0.03, 0.0035, 0.09), 0.0016, _at(0, 0, 0.045), BenchProps.STEEL, GLOSS, 1, 0.0)
	b.cylinder(0.007, SPATULA_GRIP_RADIUS, 0.15, 0.004, _at(0, 0, 0.085, Vector3(90, 0, 0)), BenchProps.HONEY, SoftMeshBuilder.WOOD, 12)
	return BenchProps.instance(b)


## Rundlicher Klecks mit Radius 1 (wird passend gestreckt).
static func blob(color: Color) -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.ball(Vector3.ONE, Transform3D.IDENTITY, color, GLOSS, 14, 0.0)
	return BenchProps.instance(b)


## Punkt auf der Mitte des Zahnbogens; `t` von 0 (Eingussseite) bis 1.
static func get_arch_point(t: float, y: float = 0.0, offset: float = 0.0) -> Vector3:
	var angle: float = lerpf(ARCH_START, ARCH_END, t)
	return Vector3(cos(angle) * (ARCH_RADII.x + offset), y, sin(angle) * (ARCH_RADII.y + offset))


static func _arch(y: float, offset: float) -> PackedVector3Array:
	var path: PackedVector3Array = PackedVector3Array()
	for i: int in ARCH_STEPS + 1:
		path.append(get_arch_point(float(i) / ARCH_STEPS, y, offset))
	return path


## Abdrucklöffel mit Abformung: eine Rinne mit Zahnabdrücken, Griff nach +Z.
static func impression_tray() -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(0.16, 0.17), 0.03, Vector3(0, 0.002, 0), 0.35)
	var oval: Transform3D = Transform3D(Basis.from_scale(Vector3(0.08, 1.0, 0.086)), Vector3.ZERO)
	b.cylinder(1.02, 1.04, 0.012, 0.004, oval, BenchProps.STEEL, GLOSS, 32, 0.0)
	b.cylinder(0.98, 0.98, TRAY_FLOOR_Y - 0.008, 0.004, oval * _at(0, 0.008, 0), IMPRESSION, MATTE, 32, 0.0)
	for level: int in 3:
		var y: float = lerpf(TRAY_FLOOR_Y + 0.002, TRAY_RIM_Y - 0.007, level / 2.0)
		b.tube(_arch(y, CHANNEL_HALF + 0.006), 0.0075, Transform3D.IDENTITY, IMPRESSION, MATTE, 8)
		b.tube(_arch(y, -CHANNEL_HALF - 0.006), 0.0075, Transform3D.IDENTITY, IMPRESSION, MATTE, 8)
	for i: int in IMPRINT_COUNT:
		var point: Vector3 = get_arch_point((i + 0.5) / IMPRINT_COUNT, TRAY_FLOOR_Y)
		b.ball(Vector3(0.0085, 0.0016, 0.0085), _at(point.x, point.y, point.z), IMPRINT, MATTE, 10, 0.0)
	b.box(Vector3(0.026, 0.008, 0.11), 0.004, _at(0, 0.008, 0.125), BenchProps.STEEL, GLOSS)
	return BenchProps.instance(b)


## Ring um den präparierten Stumpf.
static func die_ring() -> MeshInstance3D:
	var path: PackedVector3Array = PackedVector3Array()
	for i: int in 25:
		path.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * 0.023)
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.tube(path, 0.0018, Transform3D.IDENTITY, BenchProps.RING, GLOSS, 6)
	return BenchProps.instance(b)


## Farbe eines Teils zur Laufzeit ändern (ersetzt die Eckpunktfarben).
static func tint(node: MeshInstance3D, color: Color) -> void:
	var material: StandardMaterial3D = node.material_override as StandardMaterial3D
	if material == null:
		material = StandardMaterial3D.new()
		material.roughness = 0.45
		node.material_override = material
	material.albedo_color = color


## Farbe von Pulver- oder Staubteilchen ändern.
static func tint_particles(particles: CPUParticles3D, color: Color) -> void:
	var material: StandardMaterial3D = particles.material_override as StandardMaterial3D
	if material == null:
		material = StandardMaterial3D.new()
		particles.material_override = material
	material.albedo_color = color

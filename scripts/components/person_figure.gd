class_name PersonFigure
extends Node3D
## Runde Figur mit großem Kopf für Mitarbeiter und Besucher. Haut, Haare und
## Brille ergeben sich aus dem Namen – dieselbe Person sieht immer gleich aus.
## Blickrichtung ist −Z. Beine und Arme bewegen sich beim Gehen und Tragen.

enum Outfit { TECHNICIAN, DENTIST }

const HAIR_STYLE_COUNT: int = 5
const SKIN_COLORS: Array[Color] = [
	Color(1.0, 0.83, 0.7), Color(0.96, 0.75, 0.58), Color(0.8, 0.57, 0.4), Color(0.56, 0.37, 0.26),
]
const HAIR_COLORS: Array[Color] = [
	Color(0.3, 0.2, 0.16), Color(0.55, 0.33, 0.18), Color(0.95, 0.75, 0.4), Color(0.82, 0.42, 0.22), Color(0.72, 0.73, 0.76),
]
const WHITE: Color = Color(1.0, 0.99, 0.96)
const INK: Color = Color(0.13, 0.27, 0.33)
const MASK_COLOR: Color = Color(0.68, 0.9, 0.93)
const SHOE_COLOR: Color = Color(0.98, 0.96, 0.9)
const TROUSER_COLOR: Color = Color(0.93, 0.92, 0.88)
const CHEEK_COLOR: Color = Color(0.96, 0.55, 0.52)
const STEEL: Color = Color(0.8, 0.84, 0.88)

const HEAD_CENTER: Vector3 = Vector3(0, 1.27, 0)
const HEAD_RADII: Vector3 = Vector3(0.27, 0.255, 0.25)
const HIP: Vector3 = Vector3(0.095, 0.42, 0)
const SHOULDER: Vector3 = Vector3(0.215, 0.9, 0)

const STRIDE_SPEED: float = 9.0
const STRIDE_ANGLE: float = 0.55
const ARM_SWING: float = 0.45
const BOB_HEIGHT: float = 0.025
const CARRY_ANGLE: float = 1.35
const WORK_ANGLE: float = 1.05
const WORK_WOBBLE: float = 0.16
const BLEND_SPEED: float = 9.0

var is_walking: bool = false
var is_carrying: bool = false
var is_working: bool = false

var _time: float = 0.0
var _model: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []


## Figur aufbauen; `person_name` bestimmt das Aussehen.
func build(outfit: Outfit, clothes_color: Color, person_name: String) -> void:
	for child: Node in get_children():
		child.queue_free()
	_legs.clear()
	_arms.clear()
	var look: int = absi(person_name.hash())
	var skin: Color = SKIN_COLORS[look % SKIN_COLORS.size()]
	@warning_ignore("integer_division")
	var hair: Color = HAIR_COLORS[look / 7 % HAIR_COLORS.size()]
	@warning_ignore("integer_division")
	var hair_style: int = look / 41 % HAIR_STYLE_COUNT
	@warning_ignore("integer_division")
	var has_glasses: bool = look / 211 % 3 == 0
	# Die Bauteile entstehen mit Vorderseite +Z und werden als Ganzes gedreht.
	_model = Node3D.new()
	_model.rotation.y = PI
	add_child(_model)
	var body: SoftMeshBuilder = SoftMeshBuilder.new()
	_build_torso(body, outfit, clothes_color, skin)
	_build_head(body, outfit, skin, hair, hair_style, has_glasses)
	_add_part(body, _model, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_legs.append(_add_part(_make_leg(), _model, Vector3(side * HIP.x, HIP.y, HIP.z)))
		var sleeve: Color = WHITE if outfit == Outfit.DENTIST else clothes_color
		_arms.append(_add_part(_make_arm(sleeve, skin, outfit == Outfit.DENTIST), _model, Vector3(side * SHOULDER.x, SHOULDER.y, SHOULDER.z)))
	var shadow: SoftMeshBuilder = SoftMeshBuilder.new()
	shadow.contact(Vector2(0.3, 0.2), 0.16, Vector3(0, 0.008, 0), 0.45)
	_add_part(shadow, self, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if _model == null:
		return
	_time += delta
	var stride: float = sin(_time * STRIDE_SPEED) if is_walking else 0.0
	var blend: float = minf(1.0, BLEND_SPEED * delta)
	_model.position.y = lerpf(_model.position.y, absf(stride) * BOB_HEIGHT, blend)
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, stride * side * STRIDE_ANGLE, blend)
		var arm_angle: float = -stride * side * ARM_SWING
		if is_carrying:
			arm_angle = -CARRY_ANGLE
		elif is_working:
			arm_angle = -WORK_ANGLE + sin(_time * STRIDE_SPEED + side) * WORK_WOBBLE
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arm_angle, blend)


func _add_part(builder: SoftMeshBuilder, parent: Node3D, at: Vector3) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = builder.commit()
	part.position = at
	parent.add_child(part)
	return part


static func _at(x: float, y: float, z: float, rotation_degrees: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rotation_degrees * PI / 180.0), Vector3(x, y, z))


static func _on_head(x: float, y: float, z: float, rotation_degrees: Vector3 = Vector3.ZERO) -> Transform3D:
	return _at(HEAD_CENTER.x + x, HEAD_CENTER.y + y, HEAD_CENTER.z + z, rotation_degrees)


static func _build_torso(b: SoftMeshBuilder, outfit: Outfit, clothes: Color, skin: Color) -> void:
	var is_dentist: bool = outfit == Outfit.DENTIST
	var top: Color = WHITE if is_dentist else clothes
	var hem: float = 0.27 if is_dentist else 0.38
	b.lathe(PackedVector2Array([
		Vector2(0, hem), Vector2(0.2, hem), Vector2(0.225, hem + 0.03), Vector2(0.222, 0.6),
		Vector2(0.205, 0.8), Vector2(0.17, 0.94), Vector2(0.09, 1.0), Vector2(0, 1.01),
	]), Transform3D.IDENTITY, top, SoftMeshBuilder.MATTE, 18)
	b.cylinder(0.075, 0.075, 0.1, 0.02, _at(0, 0.96, 0), skin, SoftMeshBuilder.MATTE, 12)
	if is_dentist:
		b.box(Vector3(0.11, 0.22, 0.05), 0.02, _at(0, 0.86, 0.165, Vector3(-14, 0, 0)), clothes)
		for i: int in 3:
			b.ball(Vector3(0.014, 0.014, 0.008), _at(0, 0.68 - i * 0.12, 0.224), INK, SoftMeshBuilder.GLOSS, 8, 0.0)
	else:
		# Kasack mit V-Ausschnitt, heller Kante und Brusttasche samt Stiften
		b.box(Vector3(0.085, 0.085, 0.03), 0.01, _at(0, 0.915, 0.176, Vector3(-18, 0, 45)), skin, SoftMeshBuilder.MATTE, 1)
		b.box(Vector3(0.1, 0.09, 0.03), 0.012, _at(-0.1, 0.73, 0.19, Vector3(-6, -26, 0)), clothes.lerp(WHITE, 0.3), SoftMeshBuilder.MATTE, 1)
		b.cylinder(0.009, 0.009, 0.08, 0.004, _at(-0.115, 0.745, 0.19), CHEEK_COLOR, SoftMeshBuilder.GLOSS, 8)
		b.cylinder(0.009, 0.009, 0.07, 0.004, _at(-0.085, 0.745, 0.2), MASK_COLOR, SoftMeshBuilder.GLOSS, 8)


static func _build_head(b: SoftMeshBuilder, outfit: Outfit, skin: Color, hair: Color, hair_style: int, has_glasses: bool) -> void:
	b.ball(HEAD_RADII, _on_head(0, 0, 0), skin, SoftMeshBuilder.MATTE, 22, 0.12)
	for side: float in [-1.0, 1.0]:
		b.ball(Vector3(0.04, 0.055, 0.035), _on_head(side * 0.265, -0.02, 0), skin, SoftMeshBuilder.MATTE, 10)
		b.ball(Vector3(0.03, 0.04, 0.014), _on_head(side * 0.095, 0.0, 0.234, Vector3(0, side * 20, 0)), INK, SoftMeshBuilder.GLOSS, 12, 0.0)
		b.ball(Vector3.ONE * 0.01, _on_head(side * 0.095 - 0.01, 0.016, 0.248), WHITE, SoftMeshBuilder.GLOW, 6, 0.0)
		b.box(Vector3(0.07, 0.016, 0.02), 0.008, _on_head(side * 0.1, 0.075, 0.226, Vector3(-16, side * 22, side * -8)), hair, SoftMeshBuilder.MATTE, 1, 0.0)
		if has_glasses:
			var ring: PackedVector3Array = PackedVector3Array()
			for i: int in 15:
				ring.append(Vector3(cos(TAU * i / 14), sin(TAU * i / 14), 0) * 0.062)
			b.tube(ring, 0.008, _on_head(side * 0.095, 0.0, 0.258, Vector3(0, side * 16, 0)), INK, SoftMeshBuilder.GLOSS, 6)
	if outfit == Outfit.DENTIST:
		_build_dentist_face(b, skin)
	else:
		# Mundschutz: gewölbtes Tuch über Nase und Mund mit Bändern zu den Ohren
		b.ball(Vector3(0.155, 0.085, 0.075), _on_head(0, -0.115, 0.17), MASK_COLOR, SoftMeshBuilder.MATTE, 16, 0.12)
		for side: float in [-1.0, 1.0]:
			b.tube(PackedVector3Array([Vector3(side * 0.13, -0.09, 0.2), Vector3(side * 0.225, -0.055, 0.125), Vector3(side * 0.268, -0.01, 0.02)]),
				0.007, _on_head(0, 0, 0), WHITE, SoftMeshBuilder.MATTE, 6)
	_build_hair(b, hair, hair_style)


static func _build_dentist_face(b: SoftMeshBuilder, skin: Color) -> void:
	b.ball(Vector3(0.026, 0.022, 0.022), _on_head(0, -0.045, 0.252), skin.lerp(CHEEK_COLOR, 0.35), SoftMeshBuilder.MATTE, 10, 0.0)
	for i: int in 7:
		var t: float = (i - 3) / 3.0
		b.ball(Vector3(0.012, 0.009, 0.007), _on_head(t * 0.06, -0.115 + t * t * 0.022, 0.226 - absf(t) * 0.01), INK, SoftMeshBuilder.MATTE, 6, 0.0)
	for side: float in [-1.0, 1.0]:
		b.ball(Vector3(0.036, 0.024, 0.01), _on_head(side * 0.155, -0.07, 0.19, Vector3(0, side * 40, 0)), skin.lerp(CHEEK_COLOR, 0.65), SoftMeshBuilder.MATTE, 10, 0.0)
	# Stirnspiegel am Band
	var band: PackedVector3Array = PackedVector3Array()
	for i: int in 25:
		band.append(Vector3(cos(TAU * i / 24) * 0.262, 0, sin(TAU * i / 24) * 0.244))
	b.tube(band, 0.016, _on_head(0, 0.115, 0), INK, SoftMeshBuilder.MATTE, 6)
	b.cylinder(0.075, 0.07, 0.022, 0.008, _on_head(0, 0.15, 0.235, Vector3(72, 0, 0)), STEEL, SoftMeshBuilder.GLOSS, 18, 0.0)
	b.cylinder(0.018, 0.018, 0.026, 0.004, _on_head(0, 0.15, 0.235, Vector3(72, 0, 0)), INK, SoftMeshBuilder.MATTE, 10, 0.0)


static func _build_hair(b: SoftMeshBuilder, color: Color, style: int) -> void:
	# Haarkappe: etwas größer als der Kopf, nach hinten gekippt – das Gesicht bleibt frei.
	var cap: PackedVector2Array = PackedVector2Array()
	for i: int in 8:
		var a: float = PI * 0.5 * i / 7.0
		cap.append(Vector2(cos(a), sin(a)))
	b.lathe(cap, _on_head(0, 0.02, -0.02, Vector3(-24, 0, 0)) * Transform3D(Basis.from_scale(Vector3(0.288, 0.262, 0.272)), Vector3.ZERO),
		color, SoftMeshBuilder.MATTE, 22, 0.1)
	match style:
		0: # Kurz mit Tolle
			b.ball(Vector3(0.14, 0.06, 0.08), _on_head(0.05, 0.225, 0.12, Vector3(20, 0, -12)), color, SoftMeshBuilder.MATTE, 12, 0.1)
		1: # Dutt
			b.ball(Vector3(0.1, 0.095, 0.1), _on_head(0, 0.3, -0.07), color, SoftMeshBuilder.MATTE, 14)
		2: # Locken
			for i: int in 11:
				var angle: float = TAU * i / 11.0
				b.ball(Vector3.ONE * 0.092, _on_head(cos(angle) * 0.2, 0.15 + (0.05 if sin(angle) > 0.0 else -0.05), sin(angle) * 0.17 - 0.04), color, SoftMeshBuilder.MATTE, 10)
			b.ball(Vector3(0.17, 0.1, 0.16), _on_head(0, 0.22, -0.03), color, SoftMeshBuilder.MATTE, 12)
		3: # Kinnlang
			b.ball(Vector3(0.27, 0.25, 0.17), _on_head(0, -0.08, -0.115), color, SoftMeshBuilder.MATTE, 16)
			for side: float in [-1.0, 1.0]:
				b.ball(Vector3(0.05, 0.17, 0.08), _on_head(side * 0.25, -0.08, 0.02), color, SoftMeshBuilder.MATTE, 12)
		4: # Pferdeschwanz
			b.tube(PackedVector3Array([Vector3(0, 0.13, -0.24), Vector3(0, 0.12, -0.33), Vector3(0, 0.0, -0.37), Vector3(0, -0.13, -0.35)]),
				0.055, _on_head(0, 0, 0), color, SoftMeshBuilder.MATTE, 10, 0.1)
			b.ball(Vector3(0.05, 0.05, 0.03), _on_head(0, 0.13, -0.26), CHEEK_COLOR, SoftMeshBuilder.GLOSS, 10)


static func _make_leg() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.cylinder(0.07, 0.085, 0.37, 0.03, _at(0, -0.35, 0), TROUSER_COLOR, SoftMeshBuilder.MATTE, 12)
	b.box(Vector3(0.14, 0.09, 0.23), 0.042, _at(0, -0.375, 0.035), SHOE_COLOR, SoftMeshBuilder.GLOSS)
	b.box(Vector3(0.145, 0.03, 0.235), 0.014, _at(0, -0.405, 0.035), CHEEK_COLOR, SoftMeshBuilder.MATTE, 1)
	return b


static func _make_arm(sleeve: Color, skin: Color, long_sleeve: bool) -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var elbow: Vector3 = Vector3(0, -0.17, 0)
	var hand: Vector3 = Vector3(0, -0.34, 0)
	b.tube(PackedVector3Array([Vector3.ZERO, elbow]), 0.062, Transform3D.IDENTITY, sleeve, SoftMeshBuilder.MATTE, 10)
	b.tube(PackedVector3Array([elbow, hand]), 0.058 if long_sleeve else 0.045, Transform3D.IDENTITY, sleeve if long_sleeve else skin, SoftMeshBuilder.MATTE, 10)
	b.ball(Vector3(0.056, 0.06, 0.056), Transform3D(Basis.IDENTITY, hand + Vector3(0, -0.03, 0)), skin, SoftMeshBuilder.MATTE, 12)
	return b

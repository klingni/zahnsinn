class_name SawModel
extends Node3D
## Ausgegossenes Modell auf der Sockelplatte: drei Segmente, die nach dem
## Sägen einzeln herausnehmbar sind. Sägefugen wachsen von oben nach unten.

const STONE_HEIGHT: float = 0.022
const STONE_HALF: float = 0.0135
const STONE_TOP: float = SawProps.PLATE_TOP + STONE_HEIGHT
## Fuge etwas größer als der Sockel, damit sie außen sichtbar ist.
const KERF_WIDTH: float = 0.0017
const KERF_MARGIN: float = 0.0004
const KERF_COLOR: Color = Color(0.33, 0.24, 0.16)
const LIFT_HEIGHT: float = 0.045
const LIFT_TILT_DEGREES: float = 38.0

var _segments: Array[MeshInstance3D] = []
var _kerfs: Array[MeshInstance3D] = []


static func create(color: Color) -> SawModel:
	var model: SawModel = SawModel.new()
	model.add_child(SawProps.plate(false))
	for segment: Vector2 in SawModelRules.get_segments():
		var node: MeshInstance3D = _build_segment(segment, color)
		model._segments.append(node)
		model.add_child(node)
	for cut: float in SawModelRules.get_cuts():
		var b: SoftMeshBuilder = SoftMeshBuilder.new()
		b.box(Vector3(KERF_WIDTH, 1.0, (STONE_HALF + KERF_MARGIN) * 2.0), 0.0001, Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)),
			KERF_COLOR, SoftMeshBuilder.MATTE, 1, 0.0)
		var kerf: MeshInstance3D = BenchProps.instance(b)
		kerf.transform = SawProps.tooth_transform(cut, STONE_TOP + KERF_MARGIN)
		kerf.visible = false
		model._kerfs.append(kerf)
		model.add_child(kerf)
	return model


## Ein Segment mit Zähnen und den Pins, die unten herausschauen.
static func _build_segment(segment: Vector2, color: Color) -> MeshInstance3D:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var profile: PackedVector2Array = PackedVector2Array([Vector2(-STONE_HALF, 0.0), Vector2(STONE_HALF, 0.0), Vector2(STONE_HALF, STONE_HEIGHT - 0.004),
		Vector2(STONE_HALF - 0.003, STONE_HEIGHT), Vector2(-STONE_HALF + 0.003, STONE_HEIGHT), Vector2(-STONE_HALF, STONE_HEIGHT - 0.004)])
	b.sweep(SawProps.arch_path(segment.x, segment.y, SawProps.PLATE_TOP), profile, Transform3D.IDENTITY, color)
	for i: int in SawModelRules.TOOTH_COUNT:
		var t: float = (i + 0.5) / SawModelRules.TOOTH_COUNT
		if t < segment.x or t > segment.y:
			continue
		if i == SawModelRules.DIE_TOOTH:
			_add_die(b, SawProps.tooth_transform(t, STONE_TOP), color.lightened(0.18))
		else:
			_add_tooth(b, SawProps.tooth_transform(t, STONE_TOP), SawProps.tooth_size(i), color.lightened(0.18))
	for t: float in SawModelRules.get_pin_positions():
		if t > segment.x and t < segment.y:
			SawProps.add_pin(b, Transform3D(Basis.IDENTITY, SawProps.to_plate(SawProps.get_plate_point(t), SawProps.PLATE_TOP - SawProps.PIN_SEAT)))
	return BenchProps.instance(b)


static func _add_tooth(b: SoftMeshBuilder, at: Transform3D, size: Vector3, color: Color) -> void:
	b.box(size, minf(size.x, size.z) * 0.36, at.translated_local(Vector3(0, size.y * 0.42, 0)), color, SoftMeshBuilder.MATTE, 3, 0.3)
	if size.z < 0.01:
		return
	for x: float in [-0.25, 0.25]:
		for z: float in [-0.25, 0.25]:
			b.ball(Vector3(size.x * 0.25, 0.003, size.z * 0.25), at.translated_local(Vector3(size.x * x, size.y * 0.88, size.z * z)), color,
				SoftMeshBuilder.MATTE, 8, 0.0)


## Beschliffener Stumpf, dessen Grenze noch halb im Gips steckt.
static func _add_die(b: SoftMeshBuilder, at: Transform3D, color: Color) -> void:
	b.cylinder(0.0078, 0.0074, 0.003, 0.001, at.translated_local(Vector3(0, -0.001, 0)), color, SoftMeshBuilder.MATTE, 18, 0.0)
	b.cylinder(0.0062, 0.0046, 0.0105, 0.0022, at.translated_local(Vector3(0, 0.001, 0)), color, SoftMeshBuilder.MATTE, 18, 0.2)


## Modell so legen, dass die Schnittstelle bei `target` nach vorn (+Z) zeigt.
static func get_cut_transform(cut: float, target: Vector3) -> Transform3D:
	var facing: Basis = SawProps.tooth_transform(cut, 0.0).basis.inverse()
	return Transform3D(facing, target - facing * PlasterProps.get_arch_point(cut))


## Fuge zeigen: `offset` seitlich, `depth` ab Oberkante Sockel.
func set_kerf(index: int, offset: float, depth: float) -> void:
	var kerf: MeshInstance3D = _kerfs[index]
	kerf.visible = depth > 0.0
	var at: Transform3D = SawProps.tooth_transform(SawModelRules.get_cuts()[index], STONE_TOP + KERF_MARGIN)
	kerf.transform = at.translated_local(Vector3(offset, 0, 0)).scaled_local(Vector3(1.0, maxf(depth, 0.0001), 1.0))


## Der gesägte Stumpf lässt sich herausnehmen – leicht gekippt, damit man die Pins sieht.
func lift_die(seconds: float) -> void:
	for kerf: MeshInstance3D in _kerfs:
		kerf.visible = false
	var at: Transform3D = SawProps.tooth_transform((SawModelRules.DIE_TOOTH + 0.5) / SawModelRules.TOOTH_COUNT, STONE_TOP)
	var lifted: Transform3D = at.translated(Vector3.UP * LIFT_HEIGHT).rotated_local(Vector3.RIGHT, deg_to_rad(-LIFT_TILT_DEGREES))
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_segments[1], "transform", lifted * at.affine_inverse(), seconds)

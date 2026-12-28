class_name DieModel
extends Node3D
## Einzelner Stumpf beim Freilegen: Unter der Präparationsgrenze sitzt noch
## Gips, der mit den Überständen der `TrimSimulation` schrumpft. Ursprung =
## Mitte in Höhe der Präparationsgrenze.

const MARGIN_RADIUS: float = 0.0165
## Der Grenzverlauf ist nicht eben.
const MARGIN_WAVE: float = 0.0014
const METERS_PER_MM: float = 0.0013
## Sauber freigelegt springt der Gips unter der Grenze leicht zurück.
const UNDERCUT: float = 0.0014
const COLLAR_HEIGHT: float = 0.0052
const COLLAR_FULL_MM: float = 2.5
const BODY_BOTTOM: float = -0.05
const PIN_SCALE: float = 1.7
const DAMAGE_COLOR: Color = Color(0.93, 0.27, 0.3)
const COLLAR_DARKEN: float = 0.2
const MATERIAL: Material = preload("res://materials/soft_matte.tres")

var _color: Color
var _mesh: ArrayMesh = ArrayMesh.new()


static func create(color: Color) -> DieModel:
	var model: DieModel = DieModel.new()
	model._color = color
	var stone: MeshInstance3D = MeshInstance3D.new()
	stone.mesh = model._mesh
	model.add_child(stone)
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	for side: float in [-1.0, 1.0]:
		SawProps.add_pin(b, Transform3D(Basis.from_scale(Vector3.ONE * PIN_SCALE), Vector3(side * 0.0075, BODY_BOTTOM - 0.02, 0.0)))
	model.add_child(BenchProps.instance(b))
	return model


static func get_margin_y(phi: float) -> float:
	return sin(phi * 2.0) * MARGIN_WAVE


## Außenrand knapp unter der Präparationsgrenze im Modellwinkel `phi`.
static func get_contact_radius(simulation: TrimSimulation, phi: float) -> float:
	return MARGIN_RADIUS - UNDERCUT + simulation.excess[TrimSimulation.segment_at(phi)] * METERS_PER_MM


func update(simulation: TrimSimulation) -> void:
	var count: int = TrimSimulation.SEGMENTS
	var columns: Array[PackedVector2Array] = []
	for i: int in count:
		columns.append(_get_profile(simulation.excess[i], TAU * i / count))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in count:
		var j: int = (i + 1) % count
		var colors: Array[Color] = _get_colors(simulation.damaged[i])
		for ring: int in columns[i].size() - 1:
			var a: Vector3 = _to_point(columns[i][ring], TAU * i / count)
			var b: Vector3 = _to_point(columns[j][ring], TAU * j / count)
			var c: Vector3 = _to_point(columns[j][ring + 1], TAU * j / count)
			var d: Vector3 = _to_point(columns[i][ring + 1], TAU * i / count)
			tool.set_color(colors[ring])
			_add_quad(tool, [a, b, c, d], _get_normal(columns[i], ring, TAU * i / count), _get_normal(columns[j], ring, TAU * j / count))
	_mesh.clear_surfaces()
	tool.commit(_mesh)
	_mesh.surface_set_material(0, MATERIAL)


static func _to_point(profile_point: Vector2, phi: float) -> Vector3:
	return Vector3(cos(phi) * profile_point.x, profile_point.y, sin(phi) * profile_point.x)


## Umriss von unten nach oben (Radius, Höhe).
static func _get_profile(excess: float, phi: float) -> PackedVector2Array:
	var y: float = get_margin_y(phi)
	var collar: float = MARGIN_RADIUS - UNDERCUT + excess * METERS_PER_MM
	# Überstehender Gips deckt die Grenze zu
	var cover: float = smoothstep(0.0, COLLAR_FULL_MM, excess)
	var edge: float = lerpf(MARGIN_RADIUS, maxf(collar - 0.001, MARGIN_RADIUS), cover)
	return PackedVector2Array([
		Vector2(0.0, BODY_BOTTOM), Vector2(0.0165, BODY_BOTTOM), Vector2(0.0178, BODY_BOTTOM + 0.003), Vector2(0.0182, y - 0.02),
		Vector2(collar, y - 0.0115), Vector2(collar, y - 0.0035), Vector2(edge, y + COLLAR_HEIGHT * 0.6 * cover),
		Vector2(MARGIN_RADIUS - 0.0012, y + 0.0004 + COLLAR_HEIGHT * cover), Vector2(MARGIN_RADIUS - 0.0048, y + 0.0014 + COLLAR_HEIGHT * 0.7 * cover),
		Vector2(0.0092, 0.0185), Vector2(0.0068, 0.0212), Vector2(0.0, 0.0218),
	])


## Farbe je Ring: Sockel, überstehender Gips (dunkler), Grenze, Stumpf.
func _get_colors(is_damaged: bool) -> Array[Color]:
	var rough: Color = _color.darkened(COLLAR_DARKEN)
	var stump: Color = _color.lightened(0.3)
	var margin: Color = DAMAGE_COLOR if is_damaged else stump
	return [rough, rough, rough, rough, rough, DAMAGE_COLOR if is_damaged else rough, margin, stump, stump, stump, stump]


## Kante für Kante schattiert, rundum weich.
static func _get_normal(profile: PackedVector2Array, ring: int, phi: float) -> Vector3:
	var slope: Vector2 = profile[ring + 1] - profile[ring]
	var facing: Vector2 = Vector2(slope.y, -slope.x).normalized()
	return Vector3(cos(phi) * facing.x, facing.y, sin(phi) * facing.x)


static func _add_quad(tool: SurfaceTool, p: Array[Vector3], normal_i: Vector3, normal_j: Vector3) -> void:
	var normals: Array[Vector3] = [normal_i, normal_j, normal_j, normal_i]
	for corner: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(normals[corner])
		tool.add_vertex(p[corner])

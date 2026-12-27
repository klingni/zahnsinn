class_name TrimModel
extends Node3D
## Gipsmodell am Nasstrimmer: Der Sockel wächst und schrumpft mit den
## Überständen der `TrimSimulation`. Oben zeigt eine grüne Linie die
## Sollkontur, eine rote die Grenze. Modellwinkel 0 = Frontzähne (+X).

## Halbachsen der Sollkontur und Vergrößerung (m je mm Überstand).
const RADIUS_X: float = 0.062
const RADIUS_Z: float = 0.05
const METERS_PER_MM: float = 0.0021
const BASE_HEIGHT: float = 0.022
const LINE_MM: float = 0.35
const PLASTER_DARKEN: float = 0.14
const LIMIT_COLOR: Color = Color(0.93, 0.27, 0.3)
const TARGET_COLOR: Color = Color(0.2, 0.68, 0.36)
const TEETH: int = 14
## Zahnbogen (Hufeisen, offen nach hinten).
const ARCH_START: float = PI * 0.3
const ARCH_INSET: float = 0.0135
const MATERIAL: Material = preload("res://materials/soft_matte.tres")

var _color: Color
var _mesh: ArrayMesh = ArrayMesh.new()
var _vertices: PackedVector3Array
var _normals: PackedVector3Array
var _colors: PackedColorArray


static func create(color: Color) -> TrimModel:
	var model: TrimModel = TrimModel.new()
	model._color = color
	var base: MeshInstance3D = MeshInstance3D.new()
	base.mesh = model._mesh
	model.add_child(base)
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var ridge: PackedVector3Array = PackedVector3Array()
	for i: int in TEETH:
		var phi: float = lerpf(ARCH_START, TAU - ARCH_START, float(i) / (TEETH - 1)) + PI
		var point: Vector3 = get_point(phi, get_target_radius(phi) - ARCH_INSET, BASE_HEIGHT)
		ridge.append(point)
		# Hinten Backenzähne, vorne schmale Schneidezähne
		var width: float = lerpf(0.0052, 0.0074, absf(i - (TEETH - 1) * 0.5) / (TEETH * 0.5))
		b.ball(Vector3(width, 0.009, width), Transform3D(Basis.IDENTITY, point + Vector3(0, 0.0085, 0)), color.lightened(0.35),
			SoftMeshBuilder.GLOSS, 10, 0.15)
	b.tube(ridge, 0.0082, Transform3D.IDENTITY, color.lightened(0.12), SoftMeshBuilder.MATTE, 8)
	model.add_child(BenchProps.instance(b))
	return model


## Sollkontur (Ellipse) im Modellwinkel `phi`.
static func get_target_radius(phi: float) -> float:
	return RADIUS_X * RADIUS_Z / sqrt(pow(RADIUS_Z * cos(phi), 2.0) + pow(RADIUS_X * sin(phi), 2.0))


static func get_point(phi: float, radius: float, y: float) -> Vector3:
	return Vector3(cos(phi) * radius, y, sin(phi) * radius)


## Äußerer Rand im Modellwinkel `phi`.
static func get_contact_radius(simulation: TrimSimulation, phi: float) -> float:
	return get_target_radius(phi) + simulation.excess[TrimSimulation.segment_at(phi)] * METERS_PER_MM


func update(simulation: TrimSimulation) -> void:
	_vertices = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	var count: int = TrimSimulation.SEGMENTS
	for i: int in count:
		_add_segment(simulation, i, (i + 1) % count)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh.surface_set_material(0, MATERIAL)


## Ein Tortenstück: Ringe von innen nach außen, dann die Seitenwand.
func _add_segment(simulation: TrimSimulation, i: int, j: int) -> void:
	var phi_i: float = TAU * i / TrimSimulation.SEGMENTS
	var phi_j: float = TAU * j / TrimSimulation.SEGMENTS
	var outer_i: float = get_target_radius(phi_i) + simulation.excess[i] * METERS_PER_MM
	var outer_j: float = get_target_radius(phi_j) + simulation.excess[j] * METERS_PER_MM
	var inside: Color = LIMIT_COLOR if simulation.damaged[i] else _color
	var rough: Color = _color.darkened(PLASTER_DARKEN)
	# Rand (mm zur Sollkontur) und Farbe der Ringe
	var limit: float = -TrimSimulation.LIMIT_DEPTH
	var edges: Array[float] = [limit - LINE_MM, limit + LINE_MM, -LINE_MM, LINE_MM, INF]
	var fills: Array[Color] = [inside, LIMIT_COLOR, _color, TARGET_COLOR, rough]
	var last_i: float = 0.0
	var last_j: float = 0.0
	for ring: int in edges.size():
		var next_i: float = minf(outer_i, get_target_radius(phi_i) + edges[ring] * METERS_PER_MM)
		var next_j: float = minf(outer_j, get_target_radius(phi_j) + edges[ring] * METERS_PER_MM)
		_quad(get_point(phi_i, last_i, BASE_HEIGHT), get_point(phi_j, last_j, BASE_HEIGHT),
			get_point(phi_j, next_j, BASE_HEIGHT), get_point(phi_i, next_i, BASE_HEIGHT), Vector3.UP, Vector3.UP, fills[ring], fills[ring])
		last_i = next_i
		last_j = next_j
	_quad(get_point(phi_i, outer_i, BASE_HEIGHT), get_point(phi_j, outer_j, BASE_HEIGHT), get_point(phi_j, outer_j, 0.0),
		get_point(phi_i, outer_i, 0.0), get_point(phi_i, 1.0, 0.0), get_point(phi_j, 1.0, 0.0), rough, rough.darkened(0.25))


## Viereck a-b-c-d; a und d liegen auf der ersten, b und c auf der zweiten Kante.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal_i: Vector3, normal_j: Vector3, top: Color, bottom: Color) -> void:
	_vertices.append_array([a, c, b, a, d, c])
	_normals.append_array([normal_i, normal_j, normal_j, normal_i, normal_i, normal_j])
	_colors.append_array([top, bottom, top, top, bottom, bottom])

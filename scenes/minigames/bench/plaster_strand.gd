class_name PlasterStrand
extends MeshInstance3D
## Gips in der Rinne der Abformung: ein durchgehender Strang entlang des
## Zahnbogens, dessen Höhe dem Füllstand der `PourSimulation` folgt. Die
## Fließfront läuft schräg aus.

const SECTIONS_PER_CAVITY: int = 9
## Gefälle der Fließfront innerhalb einer Vertiefung (Anteil je Abschnitt).
const FRONT_SLOPE: float = 0.05
const HALF_WIDTH: float = 0.0175
## Querschnitt: seitlicher Versatz und Höhe (Anteile), leicht gewölbt.
const PROFILE: Array[Vector2] = [
	Vector2(-1.0, 0.0), Vector2(-1.0, 0.82), Vector2(-0.6, 0.97), Vector2(0.0, 1.0), Vector2(0.6, 0.97), Vector2(1.0, 0.82), Vector2(1.0, 0.0),
]
const MATERIAL: Material = preload("res://materials/soft_gloss.tres")

var _color: Color
var _filled: float = -1.0


static func create(color: Color) -> PlasterStrand:
	var strand: PlasterStrand = PlasterStrand.new()
	strand._color = color
	strand.mesh = ArrayMesh.new()
	return strand


func update(simulation: PourSimulation) -> void:
	var total: float = 0.0
	for amount: float in simulation.fill:
		total += amount
	if is_equal_approx(total, _filled):
		return
	_filled = total
	var array_mesh: ArrayMesh = mesh as ArrayMesh
	array_mesh.clear_surfaces()
	if total <= 0.0:
		return
	var count: int = simulation.fill.size() * SECTIONS_PER_CAVITY
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for section: int in count:
		for i: int in PROFILE.size():
			tool.set_color(_color)
			tool.set_normal(_get_normal(PROFILE[i], section, count))
			tool.add_vertex(_get_vertex(PROFILE[i], section, count, get_height(simulation, section)))
	for section: int in count - 1:
		if get_height(simulation, section) <= 0.0:
			break
		for i: int in PROFILE.size() - 1:
			var a: int = section * PROFILE.size() + i
			var b: int = a + PROFILE.size()
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	tool.commit(array_mesh)
	array_mesh.surface_set_material(0, MATERIAL)


## Füllhöhe (0–1) in diesem Abschnitt des Bogens.
static func get_height(simulation: PourSimulation, section: int) -> float:
	var level: float = simulation.fill[section / SECTIONS_PER_CAVITY] / PourSimulation.CAVITY_VOLUME
	var step: int = section % SECTIONS_PER_CAVITY
	return clampf(level * (1.0 + FRONT_SLOPE * (SECTIONS_PER_CAVITY - 1)) - FRONT_SLOPE * step, 0.0, 1.0)


static func _get_vertex(profile: Vector2, section: int, count: int, height: float) -> Vector3:
	var depth: float = PlasterProps.TRAY_RIM_Y - PlasterProps.TRAY_FLOOR_Y
	return PlasterProps.get_arch_point(float(section) / (count - 1), PlasterProps.TRAY_FLOOR_Y + profile.y * height * depth, profile.x * HALF_WIDTH)


static func _get_normal(profile: Vector2, section: int, count: int) -> Vector3:
	var t: float = float(section) / (count - 1)
	var outward: Vector3 = (PlasterProps.get_arch_point(t, 0.0, 0.01) - PlasterProps.get_arch_point(t)).normalized()
	return (outward * profile.x * 0.6 + Vector3.UP).normalized()

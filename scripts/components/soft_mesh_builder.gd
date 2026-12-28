class_name SoftMeshBuilder
extends RefCounted
## Baukasten für runde, weich schattierte Low-Poly-Modelle.
##
## Wird von den Generatoren in `tools/` und zur Laufzeit für Werkstücke benutzt.
## Alle Teile eines Modells landen in EINEM Mesh mit einer Oberfläche je
## Materialart – die Farben stecken in den Eckpunkten. Das spart Zeichenaufrufe
## und hält das Spiel im Browser flüssig. Zur Unterkante hin wird jedes Teil
## etwas dunkler (angedeutete Umgebungsverdeckung).

## Materialarten (Schlüssel → Datei unter `res://materials/`).
const MATTE: StringName = &"soft_matte"
const GLOSS: StringName = &"soft_gloss"
const WOOD: StringName = &"soft_wood"
const GLASS: StringName = &"soft_glass"
const GLOW: StringName = &"soft_glow"
const CONTACT: StringName = &"contact_shadow"

const DEFAULT_SHADE: float = 0.22
const DEFAULT_SIDES: int = 20

var _surfaces: Dictionary[StringName, SurfaceTool] = {}
var _order: Array[StringName] = []


## Quader mit runden Kanten. `steps` = Unterteilungen je Rundung.
func box(size: Vector3, radius: float, at: Transform3D, color: Color, kind: StringName = MATTE,
		steps: int = 2, shade: float = DEFAULT_SHADE) -> void:
	var half: Vector3 = size * 0.5
	var r: float = minf(radius, minf(half.x, minf(half.y, half.z)))
	var inner: Vector3 = half - Vector3.ONE * r
	for axis: int in 3:
		for side: float in [-1.0, 1.0]:
			var u_axis: int = (axis + 1) % 3
			var v_axis: int = (axis + 2) % 3
			var us: PackedFloat32Array = _edge_steps(half[u_axis], r, steps)
			var vs: PackedFloat32Array = _edge_steps(half[v_axis], r, steps)
			var points: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for v: float in vs:
				for u: float in us:
					var p: Vector3 = Vector3.ZERO
					p[axis] = half[axis] * side
					p[u_axis] = u
					p[v_axis] = v
					var core: Vector3 = p.clamp(-inner, inner)
					var normal: Vector3 = (p - core).normalized()
					points.append(core + normal * r)
					normals.append(normal)
			_grid(points, normals, us.size(), vs.size(), at, color, kind, shade, -half.y, half.y)


## Rotationskörper um die Y-Achse aus einem Profil (x = Radius, y = Höhe),
## von unten nach oben.
func lathe(profile: PackedVector2Array, at: Transform3D, color: Color, kind: StringName = MATTE,
		sides: int = DEFAULT_SIDES, shade: float = DEFAULT_SHADE) -> void:
	var points: Array[Vector3] = []
	var normals: Array[Vector3] = []
	var low: float = profile[0].y
	var high: float = profile[0].y
	for i: int in profile.size():
		low = minf(low, profile[i].y)
		high = maxf(high, profile[i].y)
		var tangent: Vector2 = (profile[mini(i + 1, profile.size() - 1)] - profile[maxi(i - 1, 0)]).normalized()
		var flat: Vector2 = Vector2(tangent.y, -tangent.x)
		for s: int in sides + 1:
			var angle: float = TAU * s / sides
			var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
			points.append(out * profile[i].x + Vector3.UP * profile[i].y)
			normals.append((out * flat.x + Vector3.UP * flat.y).normalized())
	_grid(points, normals, sides + 1, profile.size(), at, color, kind, shade, low, high)


## Zylinder/Kegelstumpf mit runden Kanten, unten bei y = 0.
func cylinder(bottom_radius: float, top_radius: float, height: float, bevel: float, at: Transform3D,
		color: Color, kind: StringName = MATTE, sides: int = DEFAULT_SIDES, shade: float = DEFAULT_SHADE) -> void:
	var profile: PackedVector2Array = PackedVector2Array([Vector2(0.0, 0.0)])
	for i: int in 4:
		var a: float = PI * 0.5 * i / 3.0
		profile.append(Vector2(bottom_radius - bevel + sin(a) * bevel, bevel - cos(a) * bevel))
	for i: int in 4:
		var a: float = PI * 0.5 * i / 3.0
		profile.append(Vector2(top_radius - bevel + cos(a) * bevel, height - bevel + sin(a) * bevel))
	profile.append(Vector2(0.0, height))
	lathe(profile, at, color, kind, sides, shade)


## Kugel bzw. Ellipsoid.
func ball(radii: Vector3, at: Transform3D, color: Color, kind: StringName = MATTE,
		sides: int = 14, shade: float = DEFAULT_SHADE) -> void:
	var profile: PackedVector2Array = PackedVector2Array()
	var rings: int = maxi(sides / 2, 4)
	for i: int in rings + 1:
		var a: float = -PI * 0.5 + PI * i / rings
		profile.append(Vector2(cos(a), sin(a)))
	lathe(profile, at * Transform3D(Basis.from_scale(radii), Vector3.ZERO), color, kind, sides, shade)


## Flache Vorderseite mit runden Ecken (Richtung +Z), z. B. für Balken.
func plate(size: Vector3, radius: float, color: Color = Color.WHITE, kind: StringName = GLOW, corner_steps: int = 6) -> void:
	var tool: SurfaceTool = _get_surface(kind)
	var inner: Vector2 = Vector2(size.x, size.y) * 0.5 - Vector2.ONE * radius
	var ring: PackedVector3Array = PackedVector3Array()
	for corner: int in 4:
		var center: Vector2 = inner * [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][corner]
		for step: int in corner_steps + 1:
			var angle: float = PI * 0.5 * (corner + float(step) / corner_steps)
			ring.append(Vector3(center.x + cos(angle) * radius, center.y + sin(angle) * radius, size.z * 0.5))
	var middle: Vector3 = Vector3(0, 0, size.z * 0.5)
	for i: int in ring.size():
		_triangle(tool, [middle, ring[i], ring[(i + 1) % ring.size()]], [Vector3.BACK, Vector3.BACK, Vector3.BACK], [color, color, color])


## Rohr entlang eines Pfades mit runden Enden (Schläuche, Henkel, Schienen).
func tube(path: PackedVector3Array, radius: float, at: Transform3D, color: Color, kind: StringName = MATTE,
		sides: int = 10, shade: float = 0.0) -> void:
	var points: Array[Vector3] = []
	var normals: Array[Vector3] = []
	var last: int = path.size() - 1
	var side: Vector3 = Vector3.ZERO
	var low: float = INF
	var high: float = -INF
	for i: int in path.size():
		var along: Vector3 = (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
		# Querrichtung mitführen, damit sich das Rohr nicht verdreht
		if side == Vector3.ZERO:
			side = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT)
		side = (side - along * side.dot(along)).normalized()
		var up: Vector3 = along.cross(side)
		for s: int in sides + 1:
			var angle: float = TAU * s / sides
			var out: Vector3 = side * cos(angle) + up * sin(angle)
			points.append(path[i] + out * radius)
			normals.append(out)
		low = minf(low, path[i].y - radius)
		high = maxf(high, path[i].y + radius)
	_grid(points, normals, sides + 1, path.size(), at, color, kind, shade, low, high)
	for end: int in [0, last]:
		ball(Vector3.ONE * radius, at * Transform3D(Basis.IDENTITY, path[end]), color, kind, maxi(sides - 2, 6), shade)


## Kantiges Profil entlang eines waagerechten Pfades ziehen (z. B. Gipssockel
## auf dem Zahnbogen), mit geraden Schnittflächen an den Enden. `profile`: x =
## Abstand nach außen des Zahnbogens, y = Höhe; konvex, gegen den Uhrzeigersinn.
func sweep(path: PackedVector3Array, profile: PackedVector2Array, at: Transform3D, color: Color,
		kind: StringName = MATTE, shade: float = DEFAULT_SHADE) -> void:
	var last: int = path.size() - 1
	var outward: Array[Vector3] = []
	var low: float = INF
	var high: float = -INF
	for i: int in path.size():
		var along: Vector3 = path[mini(i + 1, last)] - path[maxi(i - 1, 0)]
		outward.append(Vector3.UP.cross(along).normalized())
	for point: Vector2 in profile:
		low = minf(low, path[0].y + point.y)
		high = maxf(high, path[0].y + point.y)
	for edge: int in profile.size():
		var from: Vector2 = profile[edge]
		var to: Vector2 = profile[(edge + 1) % profile.size()]
		var facing: Vector2 = Vector2(to.y - from.y, from.x - to.x).normalized()
		var points: Array[Vector3] = []
		var normals: Array[Vector3] = []
		for corner: Vector2 in [from, to]:
			for i: int in path.size():
				points.append(path[i] + outward[i] * corner.x + Vector3.UP * corner.y)
				normals.append(outward[i] * facing.x + Vector3.UP * facing.y)
		_grid(points, normals, path.size(), 2, at, color, kind, shade, low, high)
	for end: int in [0, last]:
		var normal: Vector3 = (path[0] - path[1] if end == 0 else path[last] - path[last - 1]).normalized()
		var points: Array[Vector3] = []
		var normals: Array[Vector3] = []
		for row: int in 2:
			for corner: int in profile.size() - 1:
				# Fächer vom ersten Profilpunkt aus
				var point: Vector2 = profile[0] if row == 0 else profile[corner + 1]
				points.append(path[end] + outward[end] * point.x + Vector3.UP * point.y)
				normals.append(normal)
		_grid(points, normals, profile.size() - 1, 2, at, color, kind, shade, low, high)


## Weicher Kontaktschatten auf einer waagerechten Fläche (y = Höhe).
func contact(size: Vector2, soft: float, at: Vector3, strength: float = 0.4) -> void:
	var tool: SurfaceTool = _get_surface(CONTACT)
	var half: Vector2 = size * 0.5
	var ring: int = 24
	for i: int in ring:
		var inner_a: Vector3 = at + _rounded_rect_point(half, i, ring, 0.0)
		var inner_b: Vector3 = at + _rounded_rect_point(half, i + 1, ring, 0.0)
		var outer_a: Vector3 = at + _rounded_rect_point(half, i, ring, soft)
		var outer_b: Vector3 = at + _rounded_rect_point(half, i + 1, ring, soft)
		var dark: Color = Color(1, 1, 1, strength)
		var clear: Color = Color(1, 1, 1, 0)
		_triangle(tool, [at, inner_a, inner_b], [Vector3.UP, Vector3.UP, Vector3.UP], [dark, dark, dark])
		_triangle(tool, [inner_a, outer_a, outer_b], [Vector3.UP, Vector3.UP, Vector3.UP], [dark, clear, clear])
		_triangle(tool, [inner_a, outer_b, inner_b], [Vector3.UP, Vector3.UP, Vector3.UP], [dark, clear, dark])


func commit() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	for kind: StringName in _order:
		var tool: SurfaceTool = _surfaces[kind]
		tool.index()
		tool.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, load("res://materials/%s.tres" % kind) as Material)
	return mesh


static func _edge_steps(half: float, radius: float, steps: int) -> PackedFloat32Array:
	var values: PackedFloat32Array = PackedFloat32Array()
	for i: int in steps + 1:
		values.append(-half + radius * i / steps)
	for i: int in steps + 1:
		values.append(half - radius + radius * i / steps)
	return values


static func _rounded_rect_point(half: Vector2, index: int, count: int, grow: float) -> Vector3:
	var angle: float = TAU * index / count
	var direction: Vector2 = Vector2(cos(angle), sin(angle))
	# Superellipse: zwischen Rechteck und Ellipse
	var stretch: float = pow(pow(absf(direction.x), 4.0) + pow(absf(direction.y), 4.0), -0.25)
	var point: Vector2 = direction * stretch * half + direction * grow
	return Vector3(point.x, 0.0, point.y)


func _get_surface(kind: StringName) -> SurfaceTool:
	if not _surfaces.has(kind):
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[kind] = tool
		_order.append(kind)
	return _surfaces[kind]


func _grid(points: Array[Vector3], normals: Array[Vector3], columns: int, rows: int, at: Transform3D,
		color: Color, kind: StringName, shade: float, low: float, high: float) -> void:
	var tool: SurfaceTool = _get_surface(kind)
	var normal_basis: Basis = at.basis.inverse().transposed()
	var p: Array[Vector3] = []
	var n: Array[Vector3] = []
	var c: Array[Color] = []
	for i: int in points.size():
		var height: float = inverse_lerp(low, high, points[i].y) if high > low else 1.0
		var dark: float = 1.0 - shade * (1.0 - smoothstep(0.0, 0.7, height))
		p.append(at * points[i])
		n.append((normal_basis * normals[i]).normalized())
		c.append(Color(color.r * dark, color.g * dark, color.b * dark, color.a))
	for row: int in rows - 1:
		for column: int in columns - 1:
			var a: int = row * columns + column
			var b: int = a + 1
			var d: int = a + columns
			var e: int = d + 1
			_triangle(tool, [p[a], p[b], p[e]], [n[a], n[b], n[e]], [c[a], c[b], c[e]])
			_triangle(tool, [p[a], p[e], p[d]], [n[a], n[e], n[d]], [c[a], c[e], c[d]])


## Dreieck ablegen; die Umlaufrichtung richtet sich nach den Normalen.
static func _triangle(tool: SurfaceTool, p: Array[Vector3], n: Array[Vector3], c: Array[Color]) -> void:
	var facing: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if facing.length_squared() < 1e-14:
		return
	var order: Array[int] = [0, 1, 2]
	if facing.dot(n[0] + n[1] + n[2]) < 0.0:
		order = [0, 2, 1]
	for i: int in order:
		tool.set_color(c[i])
		tool.set_normal(n[i])
		tool.add_vertex(p[i])

class_name WorkpieceVisual
extends Node3D
## Darstellung eines Werkstücks: Arbeitskiste mit Auftragsnummer und einem
## Inhalt, der den Bearbeitungszustand zeigt.
##
## Gesinterte Kronen werden bewusst kleiner dargestellt als der Weißling –
## Zirkon schrumpft beim Sintern um rund 20–25 %.

const FONT: Font = preload("res://scenes/ui/font_heavy.tres")
const BOX_SIZE: Vector3 = Vector3(0.22, 0.06, 0.16)
const BOX_FLOOR: float = 0.018
const BOX_COLOR: Color = Color(0.36, 0.63, 0.9)
const BOX_INSIDE_COLOR: Color = Color(0.97, 0.94, 0.86)
const PAPER_COLOR: Color = Color(1.0, 0.99, 0.95)
const PAPER_LINE_COLOR: Color = Color(0.55, 0.63, 0.68)
const DESIGN_COLOR: Color = Color(0.67, 0.55, 0.88)
const DISC_RADIUS: float = 0.058
const DISC_HEIGHT: float = 0.018
const CROWN_SIZE: Vector3 = Vector3(0.046, 0.036, 0.042)
const GREEN_STATE_COLOR: Color = Color(1.0, 0.99, 0.97)
## Weißling ist vor dem Sintern um diesen Faktor größer.
const UNSINTERED_SCALE: float = 1.25
const LID_COLOR: Color = Color(0.87, 0.66, 0.42)
const TAPE_COLOR: Color = Color(0.95, 0.5, 0.52)
## Abformlöffel (Metall) mit farbigem Abformmaterial.
const TRAY_COLOR: Color = Color(0.78, 0.82, 0.86)
const IMPRESSION_COLOR: Color = Color(0.98, 0.66, 0.72)
## Superhartgips (Klasse IV) ist oft goldbraun oder elfenbeinfarben.
const STONE_COLOR: Color = Color(0.95, 0.78, 0.48)
const PLATE_COLOR: Color = Color(0.36, 0.63, 0.66)
const PIN_COLOR: Color = Color(0.95, 0.75, 0.32)
const MODEL_SIZE: Vector3 = Vector3(0.13, 0.034, 0.1)
const DIE_GAP: float = 0.008
const SPLINT_RADIUS: float = 0.011
const SPLINT_RAW_COLOR: Color = Color(0.62, 0.84, 0.95, 0.85)
const SPLINT_CLEAR_COLOR: Color = Color(0.85, 0.95, 1.0, 0.6)
const SUPPORT_HEIGHT: float = 0.02
const ARCH_TEETH: int = 9
const LABEL_FONT_SIZE: int = 40
const LABEL_OUTLINE_SIZE: int = 14
const LABEL_OUTLINE_COLOR: Color = Color(0.13, 0.27, 0.31)
const LABEL_PIXEL_SIZE: float = 0.002
const LABEL_HEIGHT: float = 0.1

## Fertige Meshes je Zustand (und Farbe) – Werkstücke sehen oft gleich aus.
static var _mesh_cache: Dictionary[String, ArrayMesh] = {}

var _content: MeshInstance3D
var _label: Label3D


func _ready() -> void:
	var box: MeshInstance3D = MeshInstance3D.new()
	box.mesh = _get_mesh("box", _build_box)
	add_child(box)
	_content = MeshInstance3D.new()
	_content.position.y = BOX_FLOOR
	add_child(_content)
	_label = Label3D.new()
	_label.font = FONT
	_label.font_size = LABEL_FONT_SIZE
	_label.outline_size = LABEL_OUTLINE_SIZE
	_label.outline_modulate = LABEL_OUTLINE_COLOR
	_label.pixel_size = LABEL_PIXEL_SIZE
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.position.y = BOX_SIZE.y + LABEL_HEIGHT
	add_child(_label)


func show_workpiece(workpiece: Workpiece) -> void:
	if not is_node_ready():
		await ready
	if workpiece == null:
		_content.mesh = null
		_label.text = ""
		return
	_label.text = "#%d" % workpiece.order_id
	var color: Color = Color.WHITE
	if workpiece.material != null:
		color = workpiece.material.preview_color
	var state: Workpiece.State = workpiece.state
	_content.mesh = _get_mesh("%d/%s" % [state, color.to_html()], _build_content.bind(state, color))


static func _get_mesh(key: String, build: Callable) -> ArrayMesh:
	if not _mesh_cache.has(key):
		var builder: SoftMeshBuilder = SoftMeshBuilder.new()
		build.call(builder)
		_mesh_cache[key] = builder.commit()
	return _mesh_cache[key]


static func _at(x: float, y: float, z: float, turn: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, y, z))


## Offene Kiste: Boden, vier runde Wände und ein Etikett.
static func _build_box(b: SoftMeshBuilder) -> void:
	var wall: float = 0.014
	b.box(Vector3(BOX_SIZE.x - wall, BOX_FLOOR, BOX_SIZE.z - wall), 0.004, _at(0, BOX_FLOOR * 0.5, 0), BOX_INSIDE_COLOR, SoftMeshBuilder.MATTE, 1, 0.0)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(BOX_SIZE.x, BOX_SIZE.y, wall), 0.006, _at(0, BOX_SIZE.y * 0.5, side * (BOX_SIZE.z - wall) * 0.5), BOX_COLOR, SoftMeshBuilder.GLOSS)
		b.box(Vector3(wall, BOX_SIZE.y, BOX_SIZE.z), 0.006, _at(side * (BOX_SIZE.x - wall) * 0.5, BOX_SIZE.y * 0.5, 0), BOX_COLOR, SoftMeshBuilder.GLOSS)
		b.box(Vector3(0.08, 0.03, 0.004), 0.002, _at(0, BOX_SIZE.y * 0.5, side * BOX_SIZE.z * 0.5), PAPER_COLOR, SoftMeshBuilder.MATTE, 1, 0.0)


static func _build_content(b: SoftMeshBuilder, state: Workpiece.State, color: Color) -> void:
	match state:
		Workpiece.State.NONE, Workpiece.State.SCAN:
			_add_paper(b, false)
		Workpiece.State.DESIGN:
			_add_paper(b, true)
		Workpiece.State.MILLED:
			_add_disc(b, color.lerp(Color.WHITE, 0.5))
		Workpiece.State.FINISHED_GREEN:
			_add_crown(b, _at(0, 0, 0), GREEN_STATE_COLOR, UNSINTERED_SCALE, false)
		Workpiece.State.SINTERED:
			_add_crown(b, _at(0, 0, 0), color, 1.0, false)
		Workpiece.State.GLAZED:
			_add_crown(b, _at(0, 0, 0), color, 1.0, true)
		Workpiece.State.IMPRESSION, Workpiece.State.DISINFECTED:
			_add_impression(b)
		Workpiece.State.PINNED:
			_add_impression(b)
			_add_pinned_plate(b)
		Workpiece.State.CAST, Workpiece.State.TRIMMED:
			_add_model(b, false)
		Workpiece.State.DIE_MODEL:
			_add_model(b, true)
		Workpiece.State.PRINTED:
			_add_splint(b, SPLINT_RAW_COLOR, true)
		Workpiece.State.CURED:
			_add_splint(b, SPLINT_CLEAR_COLOR, true)
		Workpiece.State.POLISHED:
			_add_splint(b, SPLINT_CLEAR_COLOR, false)
		Workpiece.State.SHIPPED:
			_add_lid(b)


## Auftragszettel; mit Ausdruck der Konstruktion, sobald die Krone entworfen ist.
static func _add_paper(b: SoftMeshBuilder, with_design: bool) -> void:
	b.box(Vector3(0.16, 0.005, 0.11), 0.002, _at(0, 0.003, 0, 4.0), PAPER_COLOR, SoftMeshBuilder.MATTE, 1, 0.0)
	for i: int in 4:
		b.box(Vector3(0.06 if i % 2 == 0 else 0.045, 0.002, 0.006), 0.001, _at(-0.035, 0.006, -0.03 + i * 0.019, 4.0), PAPER_LINE_COLOR,
			SoftMeshBuilder.MATTE, 1, 0.0)
	if with_design:
		_add_crown(b, _at(0.04, 0.005, 0), DESIGN_COLOR, 0.95, true)


## Gefräste Ronde: Die Krone hängt noch im Rohling.
static func _add_disc(b: SoftMeshBuilder, color: Color) -> void:
	b.cylinder(DISC_RADIUS, DISC_RADIUS, DISC_HEIGHT, 0.004, _at(0, 0, 0), color, SoftMeshBuilder.MATTE, 24)
	b.cylinder(0.032, 0.032, 0.004, 0.001, _at(0, DISC_HEIGHT - 0.002, 0), color.darkened(0.3), SoftMeshBuilder.MATTE, 18, 0.0)
	_add_crown(b, _at(0, DISC_HEIGHT * 0.5, 0), color, 1.0, false)


## Backenzahnkrone mit vier Höckern.
static func _add_crown(b: SoftMeshBuilder, at: Transform3D, color: Color, crown_scale: float, glossy: bool) -> void:
	var base: Transform3D = at.scaled_local(Vector3.ONE * crown_scale)
	var kind: StringName = SoftMeshBuilder.GLOSS if glossy else SoftMeshBuilder.MATTE
	b.box(Vector3(CROWN_SIZE.x, CROWN_SIZE.y * 0.8, CROWN_SIZE.z), 0.013, base * _at(0, CROWN_SIZE.y * 0.4, 0), color, kind, 3, 0.3)
	for x: float in [-0.011, 0.011]:
		for z: float in [-0.0095, 0.0095]:
			b.ball(Vector3(0.0115, 0.011, 0.011), base * _at(x, CROWN_SIZE.y * 0.74, z), color, kind, 10, 0.0)


static func _arch_point(index: int, width: float, depth: float) -> Vector3:
	var angle: float = PI * index / (ARCH_TEETH - 1)
	return Vector3(cos(angle) * width, 0.0, depth * 0.45 - sin(angle) * depth)


static func _add_impression(b: SoftMeshBuilder) -> void:
	b.box(MODEL_SIZE * Vector3(1.0, 0.55, 1.0), 0.009, _at(0, 0.0095, 0), TRAY_COLOR, SoftMeshBuilder.GLOSS)
	b.box(Vector3(0.05, 0.007, 0.022), 0.003, _at(0, 0.016, -MODEL_SIZE.z * 0.55, 90.0), TRAY_COLOR, SoftMeshBuilder.GLOSS, 1)
	b.box(MODEL_SIZE * Vector3(0.9, 0.5, 0.88), 0.008, _at(0, 0.022, 0), IMPRESSION_COLOR)
	for i: int in ARCH_TEETH:
		var spot: Vector3 = _arch_point(i, 0.042, 0.058)
		b.ball(Vector3(0.0085, 0.002, 0.0075), _at(spot.x, 0.031, spot.z), IMPRESSION_COLOR.darkened(0.3), SoftMeshBuilder.MATTE, 8, 0.0)


## Gepinnte Sockelplatte, schräg an die Abformung gelehnt.
static func _add_pinned_plate(b: SoftMeshBuilder) -> void:
	var plate: Transform3D = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-58.0)), Vector3(0, 0.045, 0.052))
	b.box(Vector3(0.11, 0.007, 0.062), 0.003, plate, PLATE_COLOR, SoftMeshBuilder.GLOSS, 1)
	for column: int in 3:
		for side: float in [-1.0, 1.0]:
			b.cylinder(0.0022, 0.0022, 0.014, 0.0006, plate * _at((column - 1) * 0.036 + side * 0.007, 0.003, 0), PIN_COLOR, SoftMeshBuilder.GLOSS, 8, 0.0)


## Gipsmodell; als Sägemodell in Segmente mit herausnehmbarem Stumpf geteilt.
static func _add_model(b: SoftMeshBuilder, sawn: bool) -> void:
	if not sawn:
		b.box(MODEL_SIZE, 0.01, _at(0, MODEL_SIZE.y * 0.5, 0), STONE_COLOR)
		for i: int in ARCH_TEETH:
			var spot: Vector3 = _arch_point(i, 0.046, 0.062)
			b.ball(Vector3(0.0095, 0.013, 0.009), _at(spot.x, MODEL_SIZE.y, spot.z), STONE_COLOR.lightened(0.25), SoftMeshBuilder.MATTE, 8, 0.0)
		return
	var segment: Vector3 = Vector3((MODEL_SIZE.x - 2.0 * DIE_GAP) / 3.0, MODEL_SIZE.y, MODEL_SIZE.z * 0.7)
	b.box(Vector3(MODEL_SIZE.x + 0.01, 0.01, segment.z + 0.014), 0.004, _at(0, 0.005, 0), PLATE_COLOR, SoftMeshBuilder.GLOSS, 1)
	for i: int in 3:
		# Der mittlere Stumpf steht etwas höher – er ist herausnehmbar.
		var lift: float = 0.01 + (DIE_GAP if i == 1 else 0.0)
		var x: float = (i - 1) * (segment.x + DIE_GAP)
		b.box(segment, 0.007, _at(x, lift + segment.y * 0.5, 0), STONE_COLOR)
		var top: float = lift + segment.y
		if i == 1:
			# Beschliffener Stumpf mit freigelegter Präparationsgrenze
			b.cylinder(0.015, 0.01, 0.022, 0.005, _at(x, top - 0.002, 0), STONE_COLOR.lightened(0.25), SoftMeshBuilder.MATTE, 14)
		else:
			_add_crown(b, _at(x, top - 0.008, 0), STONE_COLOR.lightened(0.25), 0.8, false)


## Hufeisenförmige Schiene, auf Wunsch noch mit Stützstrukturen.
static func _add_splint(b: SoftMeshBuilder, color: Color, with_supports: bool) -> void:
	var lift: float = SPLINT_RADIUS + (SUPPORT_HEIGHT if with_supports else 0.0)
	var path: PackedVector3Array = PackedVector3Array()
	for i: int in ARCH_TEETH:
		path.append(_arch_point(i, 0.05, 0.075) + Vector3.UP * lift)
	b.tube(path, SPLINT_RADIUS, Transform3D.IDENTITY, color, SoftMeshBuilder.GLASS, 10, 0.15)
	if with_supports:
		for i: int in range(0, ARCH_TEETH, 2):
			b.cylinder(0.003, 0.002, SUPPORT_HEIGHT, 0.001, _at(path[i].x, 0, path[i].z), Color(color, 1.0), SoftMeshBuilder.MATTE, 6)


## Versandfertig: Karton mit Klebeband auf der Kiste.
static func _add_lid(b: SoftMeshBuilder) -> void:
	var top: float = BOX_SIZE.y - BOX_FLOOR
	b.box(Vector3(BOX_SIZE.x + 0.006, 0.02, BOX_SIZE.z + 0.006), 0.007, _at(0, top + 0.006, 0), LID_COLOR)
	b.box(Vector3(0.03, 0.021, BOX_SIZE.z + 0.008), 0.007, _at(0, top + 0.006, 0), TAPE_COLOR, SoftMeshBuilder.GLOSS, 1, 0.0)

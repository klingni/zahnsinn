class_name WorkpieceVisual
extends Node3D
## Platzhalter-Darstellung eines Werkstücks: Arbeitskiste mit Auftragsnummer
## und einem Inhalt, der den Bearbeitungszustand zeigt.
##
## Gesinterte Kronen werden bewusst kleiner dargestellt als der Weißling –
## Zirkon schrumpft beim Sintern um rund 20–25 %.

const BOX_SIZE: Vector3 = Vector3(0.22, 0.06, 0.16)
const BOX_COLOR: Color = Color(0.2, 0.45, 0.75)
const PAPER_SIZE: Vector3 = Vector3(0.15, 0.004, 0.11)
const PAPER_COLOR: Color = Color(0.97, 0.97, 0.95)
const DESIGN_MARK_COLOR: Color = Color(0.35, 0.3, 0.8)
const DISC_RADIUS: float = 0.05
const DISC_HEIGHT: float = 0.016
const CROWN_RADIUS: float = 0.022
const CROWN_HEIGHT: float = 0.035
const GREEN_STATE_COLOR: Color = Color(0.98, 0.98, 0.96)
## Weißling ist vor dem Sintern um diesen Faktor größer.
const UNSINTERED_SCALE: float = 1.25
const LID_COLOR: Color = Color(0.85, 0.75, 0.55)
## Abformlöffel (Metall) mit farbigem Abformmaterial.
const TRAY_COLOR: Color = Color(0.7, 0.72, 0.75)
const IMPRESSION_COLOR: Color = Color(0.45, 0.75, 0.65)
## Superhartgips (Klasse IV) ist oft goldbraun oder elfenbeinfarben.
const STONE_COLOR: Color = Color(0.86, 0.72, 0.45)
const MODEL_SIZE: Vector3 = Vector3(0.12, 0.035, 0.08)
const DIE_GAP: float = 0.008
## Hufeisenform der Schiene aus drei Balken.
const SPLINT_BAR: Vector3 = Vector3(0.11, 0.012, 0.02)
const SPLINT_ARM: Vector3 = Vector3(0.02, 0.012, 0.08)
const SPLINT_RAW_COLOR: Color = Color(0.75, 0.85, 0.95, 0.75)
const SPLINT_CLEAR_COLOR: Color = Color(0.9, 0.95, 1.0, 0.55)
const SUPPORT_HEIGHT: float = 0.02
const LABEL_FONT_SIZE: int = 32
const LABEL_PIXEL_SIZE: float = 0.002
const LABEL_HEIGHT: float = 0.09

var _content: Node3D
var _label: Label3D


func _ready() -> void:
	var box: MeshInstance3D = _make_box(BOX_SIZE, _make_material(BOX_COLOR))
	box.position.y = BOX_SIZE.y * 0.5
	add_child(box)
	_content = Node3D.new()
	_content.position.y = BOX_SIZE.y
	add_child(_content)
	_label = Label3D.new()
	_label.font_size = LABEL_FONT_SIZE
	_label.pixel_size = LABEL_PIXEL_SIZE
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.position.y = BOX_SIZE.y + LABEL_HEIGHT
	add_child(_label)


func show_workpiece(workpiece: Workpiece) -> void:
	if not is_node_ready():
		await ready
	for child: Node in _content.get_children():
		child.queue_free()
	if workpiece == null:
		_label.text = ""
		return
	_label.text = "#%d" % workpiece.order_id
	var material_color: Color = Color.WHITE
	if workpiece.material != null:
		material_color = workpiece.material.preview_color
	match workpiece.state:
		Workpiece.State.NONE, Workpiece.State.SCAN:
			_add_paper(false)
		Workpiece.State.DESIGN:
			_add_paper(true)
		Workpiece.State.MILLED:
			var disc: MeshInstance3D = _make_disc(material_color.lerp(Color.WHITE, 0.5))
			disc.position.y = DISC_HEIGHT * 0.5
			_content.add_child(disc)
		Workpiece.State.FINISHED_GREEN:
			_add_crown(GREEN_STATE_COLOR, UNSINTERED_SCALE, false)
		Workpiece.State.SINTERED:
			_add_crown(material_color, 1.0, false)
		Workpiece.State.GLAZED:
			_add_crown(material_color, 1.0, true)
		Workpiece.State.IMPRESSION:
			_add_impression()
		Workpiece.State.CAST:
			_add_model(false)
		Workpiece.State.DIE_MODEL:
			_add_model(true)
		Workpiece.State.PRINTED:
			_add_splint(SPLINT_RAW_COLOR, true, false)
		Workpiece.State.CURED:
			_add_splint(SPLINT_CLEAR_COLOR, true, false)
		Workpiece.State.POLISHED:
			_add_splint(SPLINT_CLEAR_COLOR, false, true)
		Workpiece.State.SHIPPED:
			var lid: MeshInstance3D = _make_box(
				Vector3(BOX_SIZE.x, 0.01, BOX_SIZE.z), _make_material(LID_COLOR)
			)
			_content.add_child(lid)


func _add_paper(with_design: bool) -> void:
	var paper: MeshInstance3D = _make_box(PAPER_SIZE, _make_material(PAPER_COLOR))
	paper.position.y = PAPER_SIZE.y * 0.5
	_content.add_child(paper)
	if with_design:
		# Ausdruck der Konstruktion als farbige Fläche auf dem Auftragszettel
		var mark: MeshInstance3D = _make_box(
			Vector3(PAPER_SIZE.x * 0.4, 0.002, PAPER_SIZE.z * 0.4), _make_material(DESIGN_MARK_COLOR)
		)
		mark.position.y = PAPER_SIZE.y + 0.001
		_content.add_child(mark)


func _add_crown(color: Color, crown_scale: float, glossy: bool) -> void:
	var material: StandardMaterial3D = _make_material(color)
	if glossy:
		material.roughness = 0.05
		material.metallic_specular = 1.0
	else:
		material.roughness = 0.95
	var crown: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = CROWN_RADIUS
	mesh.height = CROWN_HEIGHT
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.material = material
	crown.mesh = mesh
	crown.scale = Vector3.ONE * crown_scale
	crown.position.y = CROWN_HEIGHT * 0.5 * crown_scale
	_content.add_child(crown)


func _add_impression() -> void:
	var tray: MeshInstance3D = _make_box(MODEL_SIZE * Vector3(1.0, 0.5, 1.0), _make_material(TRAY_COLOR))
	tray.position.y = MODEL_SIZE.y * 0.25
	_content.add_child(tray)
	var mass: MeshInstance3D = _make_box(MODEL_SIZE * Vector3(0.85, 0.4, 0.8), _make_material(IMPRESSION_COLOR))
	mass.position.y = MODEL_SIZE.y * 0.6
	_content.add_child(mass)


## Gipsmodell; als Sägemodell in Segmente mit herausnehmbarem Stumpf geteilt.
func _add_model(sawn: bool) -> void:
	var material: StandardMaterial3D = _make_material(STONE_COLOR)
	if not sawn:
		var block: MeshInstance3D = _make_box(MODEL_SIZE, material)
		block.position.y = MODEL_SIZE.y * 0.5
		_content.add_child(block)
		return
	var segment: Vector3 = Vector3((MODEL_SIZE.x - 2.0 * DIE_GAP) / 3.0, MODEL_SIZE.y, MODEL_SIZE.z)
	for i: int in 3:
		var piece: MeshInstance3D = _make_box(segment, material)
		piece.position = Vector3((i - 1) * (segment.x + DIE_GAP), segment.y * 0.5, 0.0)
		# Der mittlere Stumpf steht etwas höher – er ist herausnehmbar.
		if i == 1:
			piece.position.y += DIE_GAP
		_content.add_child(piece)


func _add_splint(color: Color, with_supports: bool, glossy: bool) -> void:
	var material: StandardMaterial3D = _make_material(color)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.05 if glossy else 0.6
	var lift: float = SUPPORT_HEIGHT if with_supports else 0.0
	var front: MeshInstance3D = _make_box(SPLINT_BAR, material)
	front.position = Vector3(0.0, lift + SPLINT_BAR.y * 0.5, SPLINT_ARM.z * 0.5)
	_content.add_child(front)
	for side: float in [-1.0, 1.0]:
		var arm: MeshInstance3D = _make_box(SPLINT_ARM, material)
		arm.position = Vector3(side * (SPLINT_BAR.x - SPLINT_ARM.x) * 0.5, lift + SPLINT_ARM.y * 0.5, 0.0)
		_content.add_child(arm)
		if with_supports:
			var support: MeshInstance3D = _make_box(Vector3(0.004, SUPPORT_HEIGHT, 0.004), material)
			support.position = Vector3(arm.position.x, SUPPORT_HEIGHT * 0.5, 0.0)
			_content.add_child(support)


func _make_disc(color: Color) -> MeshInstance3D:
	var disc: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = DISC_RADIUS
	mesh.bottom_radius = DISC_RADIUS
	mesh.height = DISC_HEIGHT
	mesh.radial_segments = 16
	mesh.material = _make_material(color)
	disc.mesh = mesh
	return disc


func _make_box(size: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = material
	mesh_instance.mesh = mesh
	return mesh_instance


func _make_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	return material

class_name ProgressDisplay3D
extends Node3D
## 3D-Anzeige über einer Station: Name plus ein Fortschrittsbalken je Platz.
## Zeigt nach lokal +Z (Vorderseite der Station).

enum SlotState { EMPTY, WAITING_FOR_OPERATOR, WORKING, DONE }

const BAR_WIDTH: float = 0.7
const BAR_HEIGHT: float = 0.07
const BAR_DEPTH: float = 0.01
const ROW_HEIGHT: float = 0.13
const TITLE_FONT_SIZE: int = 48
const SLOT_FONT_SIZE: int = 36
const OUTLINE_SIZE: int = 10
const PIXEL_SIZE: float = 0.0025
const LABEL_OFFSET_X: float = -0.05
## Längere Stationsnamen brechen um, damit sich benachbarte Anzeigen nicht überlappen.
const TITLE_MAX_WIDTH: float = 1.05

const COLOR_BACKGROUND: Color = Color(0.15, 0.15, 0.18)
const COLOR_WAITING: Color = Color(1.0, 0.6, 0.15)
const COLOR_WORKING: Color = Color(0.25, 0.6, 1.0)
const COLOR_DONE: Color = Color(0.3, 0.85, 0.35)

var _title: Label3D
var _rows: Array[Node3D] = []
var _fills: Array[MeshInstance3D] = []
var _labels: Array[Label3D] = []
var _fill_materials: Array[StandardMaterial3D] = []


## Baut die Anzeige (neu) auf – auch nach einer Kapazitätsänderung.
func setup(title: String, slot_count: int) -> void:
	for child: Node in get_children():
		child.queue_free()
	_rows.clear()
	_fills.clear()
	_labels.clear()
	_fill_materials.clear()
	_title = _make_label(title, TITLE_FONT_SIZE)
	_title.position = Vector3(0.0, ROW_HEIGHT * 0.6, 0.0)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.width = TITLE_MAX_WIDTH / PIXEL_SIZE
	_title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_title)
	for i: int in slot_count:
		_add_row(i)


func set_slot(index: int, state: SlotState, progress: float, text: String) -> void:
	if index < 0 or index >= _rows.size():
		return
	var row: Node3D = _rows[index]
	row.visible = state != SlotState.EMPTY
	if not row.visible:
		return
	var p: float = clampf(progress, 0.0, 1.0)
	var fill: MeshInstance3D = _fills[index]
	fill.visible = p > 0.0
	fill.scale.x = maxf(p, 0.001)
	fill.position.x = -BAR_WIDTH * 0.5 * (1.0 - p)
	_fill_materials[index].albedo_color = _color_for(state)
	_labels[index].text = text


func _add_row(index: int) -> void:
	var row: Node3D = Node3D.new()
	row.position = Vector3(0.0, -ROW_HEIGHT * index, 0.0)
	add_child(row)

	var background: MeshInstance3D = _make_box(Vector3(BAR_WIDTH, BAR_HEIGHT, BAR_DEPTH), COLOR_BACKGROUND)
	row.add_child(background)

	var fill_material: StandardMaterial3D = _make_material(COLOR_WORKING)
	var fill: MeshInstance3D = MeshInstance3D.new()
	var fill_mesh: BoxMesh = BoxMesh.new()
	fill_mesh.size = Vector3(BAR_WIDTH, BAR_HEIGHT, BAR_DEPTH)
	fill_mesh.material = fill_material
	fill.mesh = fill_mesh
	fill.position.z = BAR_DEPTH
	row.add_child(fill)

	var label: Label3D = _make_label("", SLOT_FONT_SIZE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.position = Vector3(-BAR_WIDTH * 0.5 + LABEL_OFFSET_X, 0.0, 0.0)
	row.add_child(label)

	row.visible = false
	_rows.append(row)
	_fills.append(fill)
	_labels.append(label)
	_fill_materials.append(fill_material)


func _make_label(text: String, font_size: int) -> Label3D:
	var label: Label3D = Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = PIXEL_SIZE
	label.outline_size = OUTLINE_SIZE
	label.modulate = Color.WHITE
	return label


func _make_box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = _make_material(color)
	mesh_instance.mesh = mesh
	return mesh_instance


func _make_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _color_for(state: SlotState) -> Color:
	match state:
		SlotState.WAITING_FOR_OPERATOR:
			return COLOR_WAITING
		SlotState.DONE:
			return COLOR_DONE
		_:
			return COLOR_WORKING

class_name ProgressDisplay3D
extends Node3D
## Wandschild einer Station: Name (und Spitzname) plus ein Fortschrittsbalken
## je Platz darunter. Zeigt nach lokal +Z (Vorderseite der Station).

enum SlotState { EMPTY, WAITING_FOR_OPERATOR, WORKING, DONE }

const SIGN_SCENE: PackedScene = preload("res://scenes/models/station_sign_model.tscn")
const FONT_TITLE: Font = preload("res://scenes/ui/font_heavy.tres")
const FONT_TEXT: Font = preload("res://scenes/ui/font_bold.tres")

const SIGN_HEIGHT: float = 0.32
## Abstand der Schildmitte vom obersten Balken.
const SIGN_OFFSET: float = 0.24
## Nutzbare Schriftfläche auf dem Schild.
const TEXT_AREA: Vector2 = Vector2(0.92, 0.23)
const TEXT_DEPTH: float = 0.036
const BAR_AREA_WIDTH: float = 1.04
const BAR_GAP: float = 0.04
const BAR_HEIGHT: float = 0.1
const BAR_DEPTH: float = 0.02
const BAR_MARGIN: float = 0.018
const ROW_HEIGHT: float = 0.13
## Ab so vielen Plätzen stehen die Balken in zwei Spalten.
const MAX_ROWS_SINGLE_COLUMN: int = 4
const TITLE_FONT_SIZE: int = 52
const MIN_FONT_SIZE: int = 20
const NICKNAME_FACTOR: float = 0.85
const SLOT_FONT_SIZE: int = 30
const PIXEL_SIZE: float = 0.0025
## Anführungszeichen, mit denen ein Spitzname beginnt (deutsch, englisch).
const NICKNAME_QUOTES: String = "„“"

const COLOR_INK: Color = Color(0.13, 0.27, 0.31)
const COLOR_NICKNAME: Color = Color(0.84, 0.31, 0.36)
const COLOR_BACKGROUND: Color = Color(0.13, 0.27, 0.31)
const COLOR_WAITING: Color = Color(0.95, 0.52, 0.12)
const COLOR_WORKING: Color = Color(0.25, 0.6, 0.85)
const COLOR_DONE: Color = Color(0.25, 0.68, 0.45)

var _rows: Array[Node3D] = []
var _fills: Array[MeshInstance3D] = []
var _labels: Array[Label3D] = []
var _fill_materials: Array[StandardMaterial3D] = []
var _bar_width: float = BAR_AREA_WIDTH


## Baut die Anzeige (neu) auf – auch nach einer Kapazitätsänderung.
func setup(title: String, slot_count: int) -> void:
	for child: Node in get_children():
		child.queue_free()
	_rows.clear()
	_fills.clear()
	_labels.clear()
	_fill_materials.clear()
	_add_sign(title)
	var columns: int = 1 if slot_count <= MAX_ROWS_SINGLE_COLUMN else 2
	_bar_width = (BAR_AREA_WIDTH - BAR_GAP * (columns - 1)) / columns
	for i: int in slot_count:
		_add_bar(i, columns)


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
	fill.position.x = -(_bar_width - 2.0 * BAR_MARGIN) * 0.5 * (1.0 - p)
	_fill_materials[index].albedo_color = _color_for(state)
	_labels[index].text = text


## Zerlegt „Fräsmaschine „Fräsident““ in Bezeichnung und Spitzname (evtl. leer).
static func split_title(title: String) -> PackedStringArray:
	for quote: String in NICKNAME_QUOTES:
		var start: int = title.find(quote)
		if start > 0:
			return PackedStringArray([title.left(start).strip_edges(), title.substr(start)])
	return PackedStringArray([title, ""])


## Größte Schrift, bei der `text` in die Fläche (in Pixeln) passt, ohne Wörter zu trennen.
static func fit_font_size(font: Font, text: String, area: Vector2, start_size: int) -> int:
	for font_size: int in range(start_size, MIN_FONT_SIZE, -2):
		var fits: bool = true
		for word: String in text.split(" "):
			fits = fits and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= area.x
		if fits and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, area.x, font_size).y <= area.y:
			return font_size
	return MIN_FONT_SIZE


func _add_sign(title: String) -> void:
	var board: Node3D = SIGN_SCENE.instantiate() as Node3D
	board.position.y = SIGN_OFFSET
	add_child(board)
	var parts: PackedStringArray = split_title(title)
	var area: Vector2 = TEXT_AREA / PIXEL_SIZE
	var has_nickname: bool = not parts[1].is_empty()
	if has_nickname:
		area.y *= 0.5
	_add_title_line(board, parts[0], area, TITLE_FONT_SIZE, COLOR_INK, TEXT_AREA.y * 0.25 if has_nickname else 0.0)
	if has_nickname:
		_add_title_line(board, parts[1], area, roundi(TITLE_FONT_SIZE * NICKNAME_FACTOR), COLOR_NICKNAME, -TEXT_AREA.y * 0.25)


func _add_title_line(board: Node3D, text: String, area: Vector2, start_size: int, color: Color, y: float) -> void:
	var label: Label3D = _make_label(text, fit_font_size(FONT_TITLE, text, area, start_size), FONT_TITLE)
	label.modulate = color
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	# Etwas Luft, damit gerundete Schriftmaße keinen zusätzlichen Umbruch auslösen
	label.width = area.x * 1.03
	label.position = Vector3(0.0, y, TEXT_DEPTH)
	board.add_child(label)


func _add_bar(index: int, columns: int) -> void:
	var row: Node3D = Node3D.new()
	var column_offset: float = (index % columns - (columns - 1) * 0.5) * (_bar_width + BAR_GAP)
	row.position = Vector3(column_offset, -ROW_HEIGHT * floorf(float(index) / columns), 0.0)
	add_child(row)
	row.add_child(_make_bar(Vector3(_bar_width, BAR_HEIGHT, BAR_DEPTH), _make_material(COLOR_BACKGROUND)))
	var fill_material: StandardMaterial3D = _make_material(COLOR_WORKING)
	var fill: MeshInstance3D = _make_bar(
		Vector3(_bar_width - 2.0 * BAR_MARGIN, BAR_HEIGHT - 2.0 * BAR_MARGIN, BAR_DEPTH), fill_material)
	fill.position.z = BAR_DEPTH * 0.5
	row.add_child(fill)
	var label: Label3D = _make_label("", SLOT_FONT_SIZE, FONT_TEXT)
	label.position.z = BAR_DEPTH * 1.5
	row.add_child(label)
	row.visible = false
	_rows.append(row)
	_fills.append(fill)
	_labels.append(label)
	_fill_materials.append(fill_material)


static func _make_label(text: String, font_size: int, font: Font) -> Label3D:
	var label: Label3D = Label3D.new()
	label.text = text
	label.font = font
	label.font_size = font_size
	label.pixel_size = PIXEL_SIZE
	label.outline_size = 0
	return label


static func _make_bar(size: Vector3, material: Material) -> MeshInstance3D:
	var builder: SoftMeshBuilder = SoftMeshBuilder.new()
	builder.plate(size, minf(size.x, size.y) * 0.5)
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = builder.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func _make_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


static func _color_for(state: SlotState) -> Color:
	match state:
		SlotState.WAITING_FOR_OPERATOR:
			return COLOR_WAITING
		SlotState.DONE:
			return COLOR_DONE
		_:
			return COLOR_WORKING

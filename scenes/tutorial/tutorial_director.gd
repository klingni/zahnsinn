class_name TutorialDirector
extends Node3D
## Führt durch den ersten Arbeitstag: Hinweis oben im Bild und ein Pfeil
## über der Station, an der es weitergeht. Den Fortschritt berechnet
## `TutorialProgress` aus dem Zustand des Anleitungs-Auftrags.

const CONTENT: ContentData = preload("res://data/content.tres")
## Höhe des Pfeils über dem Stationsursprung (m).
const ARROW_HEIGHT: float = 2.45
const BOB_AMPLITUDE: float = 0.1
const BOB_SPEED: float = 3.0
const ARROW_COLOR: Color = Color(1.0, 0.82, 0.1)
const PANEL_WIDTH: float = 420.0
## Lage des Hinweises: links unter der HUD-Leiste (rechts oben stehen die Meldungen).
const PANEL_TOP: float = 56.0
const PANEL_LEFT: float = 10.0

var _progress: TutorialProgress
var _target: Node3D
var _time: float = 0.0
var _arrow: Node3D
var _layer: CanvasLayer
var _title: Label
var _text: Label


func _ready() -> void:
	_build_arrow()
	_build_panel()
	EventBus.orders_changed.connect(_update_from_order)
	EventBus.workpiece_state_changed.connect(func(_workpiece: Workpiece) -> void: _update_from_order())
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.tutorial_changed.connect(_sync)
	EventBus.upgrades_changed.connect(_show_step)
	EventBus.settings_changed.connect(_show_step)
	_sync()


func get_current_step() -> TutorialStepData:
	return null if _progress == null else _progress.get_current_step()


func get_target() -> Node3D:
	return _target if _arrow.visible else null


func _process(delta: float) -> void:
	if not _arrow.visible or not is_instance_valid(_target):
		return
	_time += delta
	_arrow.global_position = _target.global_position + Vector3.UP * (ARROW_HEIGHT + sin(_time * BOB_SPEED) * BOB_AMPLITUDE)


func _sync() -> void:
	if not GameState.is_tutorial_active() or CONTENT.tutorial == null:
		_progress = null
		_layer.visible = false
		_arrow.visible = false
		return
	if _progress == null or _progress.step_index != GameState.tutorial_step:
		_progress = TutorialProgress.new(CONTENT.tutorial, GameState.tutorial_step)
	_update_from_order()
	_show_step()


func _update_from_order() -> void:
	if _progress == null or GameState.tutorial_order_id == 0:
		return
	var order: Order = OrderManager.get_order(GameState.tutorial_order_id)
	# Versendete Aufträge werden am nächsten Morgen aufgeräumt.
	var state: Workpiece.State = order.workpiece_state if order != null else Workpiece.State.SHIPPED
	if _progress.update(state):
		_commit()


func _on_day_ended(_day: int) -> void:
	if _progress != null and _progress.on_day_ended():
		_commit()


func _commit() -> void:
	GameState.set_tutorial_step(_progress.step_index)
	_show_step()


func _show_step() -> void:
	var step: TutorialStepData = get_current_step()
	if step == null:
		_layer.visible = false
		_arrow.visible = false
		return
	_layer.visible = true
	_title.text = tr(CONTENT.tutorial.mentor_name)
	_text.text = TouchControls.replace_key_hints(tr(step.text)) if Settings.is_touch_enabled() else tr(step.text)
	_target = _find_station(step.target_station)
	_arrow.visible = _target != null


func _find_station(station_id: StringName) -> Node3D:
	if station_id.is_empty():
		return null
	for node: Node in get_tree().get_nodes_in_group(Station.GROUP):
		var station: Station = node as Station
		if station != null and station.data.id == station_id and station.is_available():
			return station
	return null


func _build_arrow() -> void:
	_arrow = Node3D.new()
	_arrow.top_level = true
	add_child(_arrow)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = ARROW_COLOR
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var tip: MeshInstance3D = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.18
	cone.bottom_radius = 0.0
	cone.height = 0.3
	cone.radial_segments = 8
	cone.material = material
	tip.mesh = cone
	_arrow.add_child(tip)
	var shaft: MeshInstance3D = MeshInstance3D.new()
	var shaft_mesh: CylinderMesh = CylinderMesh.new()
	shaft_mesh.top_radius = 0.06
	shaft_mesh.bottom_radius = 0.06
	shaft_mesh.height = 0.3
	shaft_mesh.radial_segments = 8
	shaft_mesh.material = material
	shaft.mesh = shaft_mesh
	shaft.position = Vector3(0.0, 0.3, 0.0)
	_arrow.add_child(shaft)
	_arrow.visible = false


func _build_panel() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	var panel: PanelContainer = PanelContainer.new()
	panel.offset_left = PANEL_LEFT
	panel.offset_right = PANEL_LEFT + PANEL_WIDTH
	panel.offset_top = PANEL_TOP
	panel.grow_vertical = Control.GROW_DIRECTION_END
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)
	var content: VBoxContainer = VBoxContainer.new()
	margin.add_child(content)
	_title = Label.new()
	_title.add_theme_color_override("font_color", ARROW_COLOR)
	content.add_child(_title)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = PANEL_WIDTH - 24.0
	content.add_child(_text)
	var hint: Label = Label.new()
	hint.text = "TUTORIAL_SKIP_HINT"
	hint.add_theme_font_size_override("font_size", 13)
	hint.modulate = Color(1, 1, 1, 0.6)
	content.add_child(hint)
	_layer.visible = false

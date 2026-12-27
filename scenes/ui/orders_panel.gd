class_name OrdersPanel
extends PanelContainer
## Übersicht der offenen Aufträge (Taste Tab oder Auftragstafel) als Klebezettel.
## Gelb = wartet auf Annahme, Mint = in Arbeit, Blau = Neuanfertigung, Rosa = eilig oder überfällig.

const REFRESH_INTERVAL_MINUTES: float = 5.0
const NOTE_WIDTH: float = 215.0
const NOTE_LINE_SEPARATION: int = 1

var _minutes_since_refresh: float = 0.0

@onready var _header: HBoxContainer = %Header
@onready var _empty: Label = %Empty
@onready var _notes: GridContainer = %Notes


func _ready() -> void:
	visible = false
	var hint: PackedStringArray = KeyHint.split(tr("ORDERS_HINT"))
	_header.add_child(KeyHint.make_cap(hint[0]))
	var hint_label: Label = Label.new()
	hint_label.text = hint[1]
	_header.add_child(hint_label)
	EventBus.order_board_requested.connect(_toggle)
	EventBus.orders_changed.connect(_refresh)
	EventBus.modal_ui_changed.connect(func(is_open: bool) -> void: if is_open: visible = false)
	EventBus.time_advanced.connect(_on_time_advanced)


func _toggle() -> void:
	visible = not visible
	if visible:
		_refresh()


func _on_time_advanced(minutes: float) -> void:
	_minutes_since_refresh += minutes
	if visible and _minutes_since_refresh >= REFRESH_INTERVAL_MINUTES:
		_refresh()


func _refresh() -> void:
	_minutes_since_refresh = 0.0
	for note: Node in _notes.get_children():
		_notes.remove_child(note)
		note.queue_free()
	var orders: Array[Order] = OrderManager.get_open_orders()
	_empty.visible = orders.is_empty()
	for order: Order in orders:
		_notes.add_child(_make_note(order))


func _make_note(order: Order) -> PanelContainer:
	var note: PanelContainer = PanelContainer.new()
	note.theme_type_variation = get_note_style(order, TimeManager.get_absolute_minute())
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", NOTE_LINE_SEPARATION)
	note.add_child(lines)
	_add_line(lines, "#%d  %s" % [order.id, OrderText.format_deadline(order.deadline, TimeManager.get_day())], &"KeyCapLabel")
	_add_line(lines, OrderText.get_tags(order) + tr(order.practice.display_name), &"Label")
	_add_line(lines, OrderText.describe_work(order), &"SmallLabel")
	_add_line(lines, OrderText.get_status(order, TimeManager.get_absolute_minute()), &"SmallLabel")
	return note


static func get_note_style(order: Order, current_absolute_minute: int) -> StringName:
	if order.is_rush or order.is_late_at(current_absolute_minute):
		return &"NotePink"
	if order.is_remake:
		return &"NoteBlue"
	return &"NoteYellow" if order.status == Order.Status.WAITING else &"NoteMint"


func _add_line(parent: Control, text: String, variation: StringName) -> void:
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = NOTE_WIDTH
	parent.add_child(label)

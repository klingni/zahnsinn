class_name OrdersPanel
extends PanelContainer
## Übersicht der offenen Aufträge (Taste Tab oder Auftragstafel).

const REFRESH_INTERVAL_MINUTES: float = 5.0

var _minutes_since_refresh: float = 0.0

@onready var _list: Label = %OrderList


func _ready() -> void:
	visible = false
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
	_list.text = OrderText.format_open_orders()

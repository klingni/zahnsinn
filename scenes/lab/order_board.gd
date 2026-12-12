class_name OrderBoard
extends StaticBody3D
## Auftragstafel an der Wand: zeigt alle offenen Aufträge mit Deadline.

## Wie oft (Spielminuten) die Tafel ohne Anlass neu gezeichnet wird,
## damit „ÜBERFÄLLIG“ rechtzeitig erscheint.
const REFRESH_INTERVAL_MINUTES: float = 5.0

var _minutes_since_refresh: float = 0.0

@onready var _label: Label3D = $Text
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.display_name = "ORDERS_TITLE"
	_interactable.prompt_provider = func(_player: Player) -> String: return tr("PROMPT_VIEW_ORDERS")
	_interactable.interaction_handler = func(_player: Player) -> void: EventBus.order_board_requested.emit()
	EventBus.orders_changed.connect(_refresh)
	EventBus.day_started.connect(func(_day: int) -> void: _refresh())
	EventBus.time_advanced.connect(_on_time_advanced)
	_refresh()


func _on_time_advanced(minutes: float) -> void:
	_minutes_since_refresh += minutes
	if _minutes_since_refresh >= REFRESH_INTERVAL_MINUTES:
		_refresh()


func _refresh() -> void:
	_minutes_since_refresh = 0.0
	_label.text = tr("ORDERS_TITLE") + "\n\n" + OrderText.format_open_orders("ORDER_BOARD_LINE")

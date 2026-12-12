class_name DayEndScreen
extends Control
## Tagesabschluss-Statistik mit „Nächster Tag“.

signal next_day_requested

@onready var _title: Label = %Title
@onready var _completed: Label = %CompletedValue
@onready var _late: Label = %LateValue
@onready var _revenue: Label = %RevenueValue
@onready var _material: Label = %MaterialValue
@onready var _profit: Label = %ProfitValue
@onready var _reputation: Label = %ReputationValue
@onready var _next_button: Button = %NextButton


func _ready() -> void:
	visible = false
	_next_button.pressed.connect(_on_next_pressed)


func open(stats: DayStats) -> void:
	_title.text = tr("DAYEND_TITLE") % stats.day
	_completed.text = str(stats.orders_completed)
	_late.text = str(stats.orders_late)
	_revenue.text = tr("VALUE_MONEY") % stats.revenue
	_material.text = tr("VALUE_MONEY") % -stats.material_costs
	_profit.text = tr("VALUE_MONEY") % stats.get_profit()
	_reputation.text = tr("VALUE_SIGNED") % stats.get_reputation_delta()
	visible = true
	EventBus.modal_ui_changed.emit(true)
	_next_button.grab_focus()


func _on_next_pressed() -> void:
	visible = false
	EventBus.modal_ui_changed.emit(false)
	next_day_requested.emit()

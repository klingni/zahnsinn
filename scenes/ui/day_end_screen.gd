class_name DayEndScreen
extends Control
## Tagesabschluss-Statistik, danach geht es weiter zum Ausbau-Shop.

signal continue_requested

@onready var _title: Label = %Title
@onready var _completed: Label = %CompletedValue
@onready var _late: Label = %LateValue
@onready var _complaints: Label = %ComplaintsValue
@onready var _revenue: Label = %RevenueValue
@onready var _material: Label = %MaterialValue
@onready var _rent: Label = %RentValue
@onready var _salaries: Label = %SalariesValue
@onready var _tools: Label = %ToolsValue
@onready var _electricity: Label = %ElectricityValue
@onready var _profit: Label = %ProfitValue
@onready var _reputation: Label = %ReputationValue
@onready var _continue_button: Button = %ContinueButton


func _ready() -> void:
	visible = false
	_continue_button.pressed.connect(_on_continue_pressed)


func open(stats: DayStats) -> void:
	_title.text = tr("DAYEND_TITLE") % stats.day
	_completed.text = str(stats.orders_completed)
	_late.text = str(stats.orders_late)
	_complaints.text = str(stats.complaints)
	_revenue.text = tr("VALUE_MONEY") % stats.revenue
	_material.text = tr("VALUE_MONEY") % -stats.material_costs
	_rent.text = tr("VALUE_MONEY") % -stats.rent
	_salaries.text = tr("VALUE_MONEY") % -stats.salaries
	_tools.text = tr("VALUE_MONEY") % -stats.tool_costs
	_electricity.text = tr("VALUE_MONEY") % -stats.get_electricity_costs()
	_profit.text = tr("VALUE_MONEY") % stats.get_profit()
	_reputation.text = tr("VALUE_SIGNED") % stats.get_reputation_delta()
	visible = true
	EventBus.modal_ui_changed.emit(true)
	_continue_button.grab_focus()


func _on_continue_pressed() -> void:
	visible = false
	EventBus.modal_ui_changed.emit(false)
	continue_requested.emit()

class_name ShopScreen
extends Control
## Ausbau-Shop am Abend: Ausstattung kaufen und Personal einstellen/kündigen.

signal next_day_requested

const CONTENT: ContentData = preload("res://data/content.tres")
const ROW_SEPARATION: int = 12
const DESCRIPTION_FONT_SIZE: int = 15
const HEADER_FONT_SIZE: int = 19
const BUTTON_MIN_WIDTH: float = 200.0
const HEADER_COLOR: Color = Color(1, 0.92, 0.6)

@onready var _money: Label = %Money
@onready var _tabs: TabContainer = %Tabs
@onready var _upgrade_list: VBoxContainer = %UpgradeList
@onready var _staff_list: VBoxContainer = %StaffList
@onready var _next_day_button: Button = %NextDayButton


func _ready() -> void:
	visible = false
	_next_day_button.pressed.connect(_on_next_day_pressed)


func open() -> void:
	_rebuild()
	visible = true
	EventBus.modal_ui_changed.emit(true)
	_next_day_button.grab_focus()


func _rebuild() -> void:
	_money.text = tr("SHOP_MONEY") % GameState.money
	_clear(_upgrade_list)
	for upgrade: UpgradeData in CONTENT.upgrades:
		_upgrade_list.add_child(_make_upgrade_row(upgrade))
	_rebuild_staff()


func _rebuild_staff() -> void:
	_clear(_staff_list)
	_staff_list.add_child(_make_header(tr("SHOP_STAFF_HEADER") % GameState.get_daily_salaries()))
	if GameState.staff.is_empty():
		_staff_list.add_child(_make_description(tr("SHOP_STAFF_EMPTY")))
	for member: StaffMember in GameState.staff:
		var button: Button = _make_button(tr("SHOP_FIRE"))
		button.pressed.connect(_fire.bind(member))
		var line: String = tr("SHOP_STAFF_LINE") % [
			member.display_name, tr(member.employee_type.display_name), member.employee_type.salary_per_day
		]
		_staff_list.add_child(_make_row(line, "", button))
	_staff_list.add_child(_make_header(tr("SHOP_HIRE_HEADER")))
	for employee_type: EmployeeTypeData in CONTENT.employee_types:
		var button: Button = _make_button(tr("SHOP_HIRE") % employee_type.salary_per_day)
		if GameState.can_hire():
			button.pressed.connect(_hire.bind(employee_type))
		else:
			button.text = tr("SHOP_STAFF_FULL") % CONTENT.max_staff
			button.disabled = true
		_staff_list.add_child(_make_row(tr(employee_type.display_name), tr(employee_type.description), button))


func _make_upgrade_row(upgrade: UpgradeData) -> Control:
	var description: String = tr(upgrade.description)
	var button: Button = _make_button("")
	if GameState.has_upgrade(upgrade.id):
		button.text = tr("SHOP_OWNED")
		button.disabled = true
	elif not GameState.is_upgrade_unlocked(upgrade):
		button.text = tr("SHOP_LOCKED")
		button.disabled = true
		description += "\n" + tr("SHOP_REQUIRES") % tr(upgrade.requires.display_name)
	elif not GameState.can_buy_upgrade(upgrade):
		button.text = tr("SHOP_TOO_EXPENSIVE") % upgrade.price
		button.disabled = true
	else:
		button.text = tr("SHOP_BUY") % upgrade.price
		button.pressed.connect(_buy.bind(upgrade))
	return _make_row(tr(upgrade.display_name), description, button)


func _make_row(title_text: String, description_text: String, button: Button) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = Label.new()
	title.text = title_text
	texts.add_child(title)
	if not description_text.is_empty():
		texts.add_child(_make_description(description_text))
	row.add_child(texts)
	row.add_child(button)
	return row


func _make_button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size.x = BUTTON_MIN_WIDTH
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button


func _make_header(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", HEADER_FONT_SIZE)
	label.add_theme_color_override("font_color", HEADER_COLOR)
	return label


func _make_description(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 1.0
	label.add_theme_font_size_override("font_size", DESCRIPTION_FONT_SIZE)
	return label


func _clear(container: Container) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _buy(upgrade: UpgradeData) -> void:
	if GameState.buy_upgrade(upgrade):
		EventBus.notification_posted.emit(tr("MSG_UPGRADE_BOUGHT") % tr(upgrade.display_name))
	_rebuild()
	_next_day_button.grab_focus()


func _hire(employee_type: EmployeeTypeData) -> void:
	var member: StaffMember = GameState.hire(employee_type)
	if member != null:
		EventBus.notification_posted.emit(tr("MSG_STAFF_HIRED") % member.display_name)
	_rebuild()
	_next_day_button.grab_focus()


func _fire(member: StaffMember) -> void:
	GameState.fire(member)
	EventBus.notification_posted.emit(tr("MSG_STAFF_FIRED") % member.display_name)
	_rebuild()
	_next_day_button.grab_focus()


func _on_next_day_pressed() -> void:
	visible = false
	EventBus.modal_ui_changed.emit(false)
	next_day_requested.emit()

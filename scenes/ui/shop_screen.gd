class_name ShopScreen
extends Control
## Ausbau-Shop am Abend: Maschinen, Upgrades und Rohling-Lager kaufen.

signal next_day_requested

const CONTENT: ContentData = preload("res://data/content.tres")
const ROW_SEPARATION: int = 12
const DESCRIPTION_FONT_SIZE: int = 15
const BUTTON_MIN_WIDTH: float = 190.0

@onready var _money: Label = %Money
@onready var _list: VBoxContainer = %UpgradeList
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
	for child: Node in _list.get_children():
		child.queue_free()
	for upgrade: UpgradeData in CONTENT.upgrades:
		_list.add_child(_make_row(upgrade))


func _make_row(upgrade: UpgradeData) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = Label.new()
	title.text = tr(upgrade.display_name)
	var description: Label = Label.new()
	description.text = tr(upgrade.description)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", DESCRIPTION_FONT_SIZE)
	texts.add_child(title)
	texts.add_child(description)
	row.add_child(texts)

	var button: Button = Button.new()
	button.custom_minimum_size.x = BUTTON_MIN_WIDTH
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if GameState.has_upgrade(upgrade.id):
		button.text = tr("SHOP_OWNED")
		button.disabled = true
	elif not GameState.can_buy_upgrade(upgrade):
		button.text = tr("SHOP_TOO_EXPENSIVE") % upgrade.price
		button.disabled = true
	else:
		button.text = tr("SHOP_BUY") % upgrade.price
		button.pressed.connect(_buy.bind(upgrade))
	row.add_child(button)
	return row


func _buy(upgrade: UpgradeData) -> void:
	if GameState.buy_upgrade(upgrade):
		EventBus.notification_posted.emit(tr("MSG_UPGRADE_BOUGHT") % tr(upgrade.display_name))
	_rebuild()
	_next_day_button.grab_focus()


func _on_next_day_pressed() -> void:
	visible = false
	EventBus.modal_ui_changed.emit(false)
	next_day_requested.emit()

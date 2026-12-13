class_name Hud
extends CanvasLayer
## HUD: Uhrzeit, Tag, Geld, Ruf, Hand-Inhalt, Interaktionshinweis und Meldungen.

const NOTIFICATION_SECONDS: float = 7.0
const NOTIFICATION_FADE_SECONDS: float = 0.6
const MAX_NOTIFICATIONS: int = 4
const NOTIFICATION_WIDTH: float = 440.0

@onready var _day_label: Label = %DayLabel
@onready var _time_label: Label = %TimeLabel
@onready var _money_label: Label = %MoneyLabel
@onready var _reputation_label: Label = %ReputationLabel
@onready var _prompt_title: Label = %PromptTitle
@onready var _prompt_text: Label = %PromptText
@onready var _prompt_info: Label = %PromptInfo
@onready var _hand_label: Label = %HandLabel
@onready var _notifications: VBoxContainer = %Notifications


func _ready() -> void:
	EventBus.day_started.connect(_on_day_started)
	EventBus.time_advanced.connect(func(_minutes: float) -> void: _update_time())
	EventBus.money_changed.connect(_on_money_changed)
	EventBus.reputation_changed.connect(_on_reputation_changed)
	EventBus.interaction_prompt_changed.connect(_on_prompt_changed)
	EventBus.held_workpiece_changed.connect(_on_held_workpiece_changed)
	EventBus.notification_posted.connect(_on_notification_posted)
	_on_day_started(GameState.day)
	_on_money_changed(GameState.money)
	_on_reputation_changed(GameState.reputation)
	_on_prompt_changed("", "", false)
	_on_held_workpiece_changed(null)


func _on_day_started(day: int) -> void:
	_day_label.text = tr("HUD_DAY") % day
	_update_time()


func _update_time() -> void:
	_time_label.text = TimeManager.get_time_text()


func _on_money_changed(amount: int) -> void:
	_money_label.text = tr("HUD_MONEY") % amount


func _on_reputation_changed(value: int) -> void:
	_reputation_label.text = tr("HUD_REPUTATION") % value


func _on_prompt_changed(title: String, prompt: String, has_info: bool) -> void:
	_prompt_title.text = title
	_prompt_text.text = TouchControls.strip_key_hint(prompt) if Settings.is_touch_enabled() else prompt
	_prompt_info.text = tr("PROMPT_INFO") if has_info and not Settings.is_touch_enabled() else ""


func _on_held_workpiece_changed(workpiece: Workpiece) -> void:
	if workpiece == null:
		_hand_label.text = tr("HUD_HAND_EMPTY")
		return
	var parts: PackedStringArray = PackedStringArray()
	parts.append(tr("HUD_HAND") % [workpiece.order_id, tr(Workpiece.get_state_key(workpiece.state))])
	if workpiece.material != null:
		parts.append(tr("HUD_HAND_MATERIAL") % TextFormat.shade(workpiece.material.shade))
	parts.append(tr("HUD_QUALITY") % workpiece.quality)
	_hand_label.text = " · ".join(parts)


func _on_notification_posted(text: String) -> void:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = NOTIFICATION_WIDTH
	_notifications.add_child(label)
	while _notifications.get_child_count() > MAX_NOTIFICATIONS:
		var oldest: Node = _notifications.get_child(0)
		_notifications.remove_child(oldest)
		oldest.queue_free()
	var tween: Tween = label.create_tween()
	tween.tween_interval(NOTIFICATION_SECONDS)
	tween.tween_property(label, "modulate:a", 0.0, NOTIFICATION_FADE_SECONDS)
	tween.tween_callback(label.queue_free)

class_name Hud
extends CanvasLayer
## HUD: Uhrzeit, Tag, Geld, Ruf, Hand-Inhalt, Interaktionshinweis und Meldungen.

const NOTIFICATION_SECONDS: float = 7.0
const NOTIFICATION_FADE_SECONDS: float = 0.6
const MAX_NOTIFICATIONS: int = 4
const NOTIFICATION_WIDTH: float = 400.0
## Längere Hinweise brechen um, kurze machen die Plakette nur so breit wie nötig.
const PROMPT_WRAP_WIDTH: float = 520.0
## Kurzes Hüpfen der Plakette, wenn sich Geld oder Ruf ändern.
const POP_SCALE: float = 1.18
const POP_SECONDS: float = 0.35

@onready var _day_label: Label = %DayLabel
@onready var _time_label: Label = %TimeLabel
@onready var _money_label: Label = %MoneyLabel
@onready var _reputation_label: Label = %ReputationLabel
@onready var _money_pill: Control = %MoneyPill
@onready var _reputation_pill: Control = %ReputationPill
@onready var _prompt_panel: Control = %PromptPanel
@onready var _action_row: HBoxContainer = %ActionRow
@onready var _info_row: HBoxContainer = %InfoRow
@onready var _prompt_title: Label = %PromptTitle
@onready var _prompt_text: Label = %PromptText
@onready var _prompt_info: Label = %PromptInfo
@onready var _hand_label: Label = %HandLabel
@onready var _crosshair: Control = %Crosshair
@onready var _hand_pill: Control = %HandPill
@onready var _notifications: VBoxContainer = %Notifications

var _action_cap: PanelContainer
var _info_cap: PanelContainer


func _ready() -> void:
	_action_cap = _add_cap(_action_row)
	_info_cap = _add_cap(_info_row)
	EventBus.day_started.connect(_on_day_started)
	EventBus.bench_work_changed.connect(_on_bench_work_changed)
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
	var text: String = tr("HUD_MONEY") % amount
	if _money_label.text != text:
		_money_label.text = text
		_pop(_money_pill)


func _on_reputation_changed(value: int) -> void:
	var text: String = tr("HUD_REPUTATION") % value
	if _reputation_label.text != text:
		_reputation_label.text = text
		_pop(_reputation_pill)


func _on_prompt_changed(title: String, prompt: String, has_info: bool) -> void:
	var is_touch: bool = Settings.is_touch_enabled()
	_prompt_title.text = title
	_prompt_title.visible = not title.is_empty()
	_show_hint(_action_row, _action_cap, _prompt_text, prompt, is_touch)
	_show_hint(_info_row, _info_cap, _prompt_info, tr("PROMPT_INFO") if has_info and not is_touch else "", is_touch)
	_prompt_panel.visible = _prompt_title.visible or _action_row.visible or _info_row.visible


## Zeile „[E] Krone fräsen“ als Tastenkappe plus Text zeigen (auf dem Handy ohne Kappe).
func _show_hint(row: Control, cap: PanelContainer, label: Label, text: String, is_touch: bool) -> void:
	var parts: PackedStringArray = KeyHint.split(text)
	(cap.get_child(0) as Label).text = parts[0]
	cap.visible = not parts[0].is_empty() and not is_touch
	label.text = parts[1]
	var font: Font = label.get_theme_font("font")
	var width: float = font.get_string_size(parts[1], HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	var wraps: bool = width > PROMPT_WRAP_WIDTH
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wraps else TextServer.AUTOWRAP_OFF
	label.custom_minimum_size.x = PROMPT_WRAP_WIDTH if wraps else 0.0
	row.visible = not text.is_empty()


func _add_cap(row: HBoxContainer) -> PanelContainer:
	var cap: PanelContainer = KeyHint.make_cap("")
	row.add_child(cap)
	row.move_child(cap, 0)
	return cap


func _pop(pill: Control) -> void:
	pill.pivot_offset = pill.size * 0.5
	var tween: Tween = pill.create_tween()
	tween.tween_property(pill, "scale", Vector2.ONE, POP_SECONDS).from(Vector2.ONE * POP_SCALE) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Beim Arbeiten in 3D stören Fadenkreuz und Handanzeige.
func _on_bench_work_changed(is_active: bool) -> void:
	_crosshair.visible = not is_active
	_hand_pill.visible = not is_active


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
	var toast: PanelContainer = PanelContainer.new()
	toast.theme_type_variation = &"Toast"
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(label)
	_notifications.add_child(toast)
	while _notifications.get_child_count() > MAX_NOTIFICATIONS:
		var oldest: Node = _notifications.get_child(0)
		_notifications.remove_child(oldest)
		oldest.queue_free()
	var tween: Tween = toast.create_tween()
	tween.tween_interval(NOTIFICATION_SECONDS)
	tween.tween_property(toast, "modulate:a", 0.0, NOTIFICATION_FADE_SECONDS)
	tween.tween_callback(toast.queue_free)

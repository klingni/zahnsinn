class_name InfoPanel
extends PanelContainer
## Blendet den Infotext „So ist das in echt“ einer Station ein.

@onready var _title: Label = %InfoTitle
@onready var _text: Label = %InfoText


func _ready() -> void:
	visible = false
	EventBus.info_requested.connect(_on_info_requested)
	EventBus.modal_ui_changed.connect(func(is_open: bool) -> void: if is_open: visible = false)


func _on_info_requested(title: String, text: String) -> void:
	var title_text: String = tr("INFO_TITLE") % title
	if title.is_empty() or (visible and _title.text == title_text):
		visible = false
		return
	_title.text = title_text
	_text.text = text
	visible = true

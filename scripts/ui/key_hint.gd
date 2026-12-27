class_name KeyHint
extends RefCounted
## Tastenkappen für Bedienhinweise: zerlegt Texte wie „[E] Krone fräsen“ und
## baut kleine Kappen im Stil einer Tastatur.

const PAIR_SEPARATION: int = 5
const OVERVIEW_SEPARATOR: String = " · "


## „[E] Krone fräsen“ → ["E", "Krone fräsen"]; ohne Taste ist der erste Teil leer.
static func split(text: String) -> PackedStringArray:
	var end: int = text.find("]")
	if not text.begins_with("[") or end < 0:
		return PackedStringArray(["", text])
	return PackedStringArray([text.substr(1, end - 1), text.substr(end + 1).strip_edges()])


static func make_cap(key: String) -> PanelContainer:
	var cap: PanelContainer = PanelContainer.new()
	cap.theme_type_variation = &"KeyCap"
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label: Label = Label.new()
	label.theme_type_variation = &"KeyCapLabel"
	label.text = key
	cap.add_child(label)
	return cap


## Übersicht aus „WASD laufen · Maus umsehen“: je Eintrag Kappe und Erklärung.
static func fill_overview(container: Container, text: String) -> void:
	for entry: String in text.split(OVERVIEW_SEPARATOR):
		var pair: HBoxContainer = HBoxContainer.new()
		pair.add_theme_constant_override("separation", PAIR_SEPARATION)
		pair.add_child(make_cap(entry.get_slice(" ", 0)))
		var label: Label = Label.new()
		label.theme_type_variation = &"HintLabel"
		label.text = entry.substr(entry.find(" ") + 1)
		pair.add_child(label)
		container.add_child(pair)

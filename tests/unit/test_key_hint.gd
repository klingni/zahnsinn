extends GutTest
## Prüft das Zerlegen der Tastenhinweise und die Zettelfarben der Auftragsliste.


func test_split_separates_key_and_text() -> void:
	assert_eq(KeyHint.split("[E] Krone fräsen"), PackedStringArray(["E", "Krone fräsen"]))
	assert_eq(KeyHint.split("[Tab] Schließen"), PackedStringArray(["Tab", "Schließen"]))


func test_split_keeps_text_without_key() -> void:
	assert_eq(KeyHint.split("Hände frei"), PackedStringArray(["", "Hände frei"]))


func test_overview_creates_one_pair_per_entry() -> void:
	var container: HFlowContainer = HFlowContainer.new()
	add_child_autofree(container)
	KeyHint.fill_overview(container, "WASD laufen · E benutzen")
	assert_eq(container.get_child_count(), 2)


func test_note_color_shows_urgency() -> void:
	var order: Order = Order.new()
	order.deadline = 100
	assert_eq(OrdersPanel.get_note_style(order, 50), &"NoteYellow")
	order.is_remake = true
	assert_eq(OrdersPanel.get_note_style(order, 50), &"NoteBlue")
	order.is_rush = true
	assert_eq(OrdersPanel.get_note_style(order, 50), &"NotePink")

extends GutTest
## Wandschilder der Stationen: Spitznamen abtrennen, Schrift einpassen, Balken.

const FONT: Font = preload("res://scenes/ui/font_heavy.tres")


func test_nickname_is_split_from_german_title() -> void:
	assert_eq(ProgressDisplay3D.split_title("Sinterofen „Sinter-Klaus 2000“"),
		PackedStringArray(["Sinterofen", "„Sinter-Klaus 2000“"]))


func test_nickname_is_split_from_english_title() -> void:
	assert_eq(ProgressDisplay3D.split_title("Lab scanner “Flashlook”"), PackedStringArray(["Lab scanner", "“Flashlook”"]))


func test_title_without_nickname_stays_whole() -> void:
	assert_eq(ProgressDisplay3D.split_title("Kontrolle & Versand"), PackedStringArray(["Kontrolle & Versand", ""]))


func test_long_word_shrinks_instead_of_breaking() -> void:
	var area: Vector2 = Vector2(300, 90)
	var font_size: int = ProgressDisplay3D.fit_font_size(FONT, "Ausarbeitungsplatz", area, 52)
	assert_lt(font_size, 52)
	assert_lte(FONT.get_string_size("Ausarbeitungsplatz", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, area.x)


func test_many_slots_are_arranged_in_two_columns() -> void:
	var display: ProgressDisplay3D = add_child_autofree(ProgressDisplay3D.new())
	display.setup("Sinterofen", 8)
	display.set_slot(7, ProgressDisplay3D.SlotState.WORKING, 0.5, "#1")
	assert_almost_eq(display._rows[0].position.y, display._rows[1].position.y, 0.001)
	assert_ne(display._rows[0].position.x, display._rows[1].position.x)
	assert_true(display._rows[7].visible)
	assert_false(display._rows[6].visible)


func test_every_workpiece_state_has_a_visible_content() -> void:
	var visual: WorkpieceVisual = add_child_autofree(WorkpieceVisual.new())
	for state: Workpiece.State in Workpiece.State.values():
		var workpiece: Workpiece = Workpiece.new()
		workpiece.state = state
		visual.show_workpiece(workpiece)
		assert_gt(visual._content.mesh.get_surface_count(), 0, "Zustand %s" % Workpiece.State.find_key(state))

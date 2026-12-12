extends GutTest
## Zustandsübergänge und Qualität des Werkstücks.

const CROWN: OrderTypeData = preload("res://data/order_types/zirconia_crown.tres")


func test_new_workpiece_starts_without_state_and_full_quality() -> void:
	var w: Workpiece = Workpiece.new(1, CROWN)
	assert_eq(w.state, Workpiece.State.NONE)
	assert_eq(w.quality, Workpiece.QUALITY_MAX)


func test_full_crown_workflow_in_order() -> void:
	var w: Workpiece = Workpiece.new(1, CROWN)
	var expected: Array[Workpiece.State] = [
		Workpiece.State.SCAN,
		Workpiece.State.DESIGN,
		Workpiece.State.MILLED,
		Workpiece.State.FINISHED_GREEN,
		Workpiece.State.SINTERED,
		Workpiece.State.GLAZED,
		Workpiece.State.SHIPPED,
	]
	for s: Workpiece.State in expected:
		assert_true(w.advance_to(s), "Übergang nach %s sollte erlaubt sein" % Workpiece.State.keys()[s])
	assert_true(w.is_shipped())


func test_skipping_a_step_is_not_allowed() -> void:
	var w: Workpiece = Workpiece.new(1, CROWN)
	w.advance_to(Workpiece.State.SCAN)
	assert_false(w.advance_to(Workpiece.State.MILLED), "Fräsen ohne Konstruktion darf nicht gehen")
	assert_eq(w.state, Workpiece.State.SCAN)


func test_going_backwards_is_not_allowed() -> void:
	var w: Workpiece = Workpiece.new(1, CROWN)
	w.advance_to(Workpiece.State.SCAN)
	w.advance_to(Workpiece.State.DESIGN)
	assert_false(w.advance_to(Workpiece.State.SCAN))


func test_no_transition_after_shipping() -> void:
	var w: Workpiece = Workpiece.new(1, CROWN)
	w.state = Workpiece.State.SHIPPED
	assert_eq(w.get_next_state(), -1)


func test_without_order_type_no_transition() -> void:
	var w: Workpiece = Workpiece.new(1, null)
	assert_false(w.advance_to(Workpiece.State.SCAN))


func test_quality_is_clamped() -> void:
	var w: Workpiece = Workpiece.new(1, CROWN)
	w.reduce_quality(30)
	assert_eq(w.quality, 70)
	w.reduce_quality(500)
	assert_eq(w.quality, Workpiece.QUALITY_MIN)


func test_state_key() -> void:
	assert_eq(Workpiece.get_state_key(Workpiece.State.FINISHED_GREEN), "STATE_FINISHED_GREEN")

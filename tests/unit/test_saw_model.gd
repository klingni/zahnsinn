extends GutTest
## Sägemodell: Pinpositionen, Bewertung von Löchern und Schnitten.


func test_two_pins_in_every_segment() -> void:
	var pins: Array[float] = SawModelRules.get_pin_positions()
	assert_eq(SawModelRules.get_segments().size(), 3)
	for segment: Vector2 in SawModelRules.get_segments():
		var count: int = 0
		for t: float in pins:
			if t > segment.x and t < segment.y:
				count += 1
		assert_eq(count, 2, "2 Pins pro Segment")


func test_die_sits_between_the_two_cuts() -> void:
	var die: float = (SawModelRules.DIE_TOOTH + 0.5) / SawModelRules.TOOTH_COUNT
	assert_between(die, SawModelRules.get_cuts()[0], SawModelRules.get_cuts()[1])
	assert_eq(int(die * CastPourMinigame.CAVITY_COUNT), CastPourMinigame.DIE_INDEX, "Beim Ausgießen an derselben Stelle")


func test_hole_and_pin_scores() -> void:
	assert_eq(SawModelRules.score_hole(0.0), 1.0)
	assert_eq(SawModelRules.score_hole(SawModelRules.HOLE_ZERO), 0.0)
	assert_eq(SawModelRules.score_pin(0), 1.0)
	assert_lt(SawModelRules.score_pin(1), 1.0)
	assert_eq(SawModelRules.score_pin(9), 0.0)


func test_cut_scores() -> void:
	assert_eq(SawModelRules.score_cut(0.0, 0.0), 1.0)
	assert_eq(SawModelRules.score_cut(SawModelRules.DIE_LIMIT + 0.0001, 0.0), 0.0, "In den Stumpf gesägt")
	assert_gt(SawModelRules.score_cut(-SawModelRules.DIE_LIMIT - 0.0001, 0.0), 0.0, "Zum Nachbarzahn hin nur ungenau")
	assert_lt(SawModelRules.score_cut(0.0, 0.006), 1.0, "Nicht durchgesägt")
	assert_lt(SawModelRules.score_cut(0.0, -0.006), 1.0, "In die Platte gesägt")


func test_cut_faces_player_at_target() -> void:
	var target: Vector3 = Vector3(0.1, 0.9, 0.2)
	for cut: float in SawModelRules.get_cuts():
		var at: Transform3D = SawModel.get_cut_transform(cut, target)
		assert_true((at * PlasterProps.get_arch_point(cut)).is_equal_approx(target))
		var outward: Vector3 = at.basis * SawProps.tooth_transform(cut, 0.0).basis.z
		assert_true(outward.is_equal_approx(Vector3.BACK), "Außenseite zeigt zum Spieler (+Z)")

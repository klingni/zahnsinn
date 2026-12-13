extends GutTest
## Bewertung der Minispiele und Fräserverschleiß.

const SCALE: PackedStringArray = ["A1", "A2", "A3", "A3,5", "A4", "B1", "B2", "B3"]


func test_penalty_scales_with_score() -> void:
	assert_eq(MinigameRules.get_penalty(1.0, 20), 0)
	assert_eq(MinigameRules.get_penalty(0.5, 20), 10)
	assert_eq(MinigameRules.get_penalty(0.0, 20), 20)
	assert_eq(MinigameRules.get_penalty(-3.0, 20), 20, "Ergebnis wird begrenzt")


func test_plaster_score() -> void:
	assert_eq(MinigameRules.score_tolerance(23.5, 23.0, 0.8, 5.0), 1.0, "Innerhalb der Toleranz")
	assert_eq(MinigameRules.score_tolerance(30.0, 23.0, 0.8, 5.0), 0.0, "Viel zu viel Wasser")
	assert_almost_eq(MinigameRules.score_tolerance(25.9, 23.0, 0.8, 5.0), 0.5, 0.001)


func test_mixing_time_range() -> void:
	assert_eq(MinigameRules.score_range(38.0, 30.0, 45.0, 20.0), 1.0, "Im empfohlenen Bereich")
	assert_almost_eq(MinigameRules.score_range(55.0, 30.0, 45.0, 20.0), 0.5, 0.001)
	assert_eq(MinigameRules.score_range(5.0, 30.0, 45.0, 20.0), 0.0, "Viel zu kurz gerührt")


func test_nesting_score() -> void:
	assert_eq(MinigameRules.score_nesting(-1.0, 8.0), 0.0, "Überlappung zerstört die Krone")
	assert_eq(MinigameRules.score_nesting(4.0, 8.0), 0.5)
	assert_eq(MinigameRules.score_nesting(20.0, 8.0), 1.0)


func test_shade_score() -> void:
	assert_eq(MinigameRules.score_shade("A3", "A3", SCALE), 1.0)
	assert_eq(MinigameRules.score_shade("A2", "A3", SCALE), MinigameRules.SHADE_NEIGHBOUR_SCORE)
	assert_eq(MinigameRules.score_shade("A1", "A3", SCALE), 0.0, "Zwei Stufen daneben")
	assert_eq(MinigameRules.score_shade("B2", "A2", SCALE), 0.0, "Andere Farbgruppe")
	assert_eq(MinigameRules.score_shade("A4", "B1", SCALE), 0.0, "Nachbarn in der Liste, aber andere Gruppe")


func test_tool_wear_penalty() -> void:
	assert_eq(MinigameRules.get_tool_wear_penalty(0.3, 12), 0, "Scharfer Fräser")
	assert_eq(MinigameRules.get_tool_wear_penalty(MinigameRules.TOOL_WEAR_WARNING, 12), 0)
	assert_eq(MinigameRules.get_tool_wear_penalty(0.8, 12), 6)
	assert_eq(MinigameRules.get_tool_wear_penalty(1.5, 12), 12)

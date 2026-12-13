extends GutTest
## Bildschirm-Joystick: Auslenkung, Begrenzung, Totzone.

const RADIUS: float = 100.0


func test_idle_gives_no_output() -> void:
	var stick: TouchJoystick = TouchJoystick.new(RADIUS)
	assert_eq(stick.get_output(), Vector2.ZERO)


func test_full_deflection_is_length_one() -> void:
	var stick: TouchJoystick = TouchJoystick.new(RADIUS)
	stick.press(Vector2(200, 300))
	stick.drag(Vector2(500, 300))
	assert_almost_eq(stick.get_output().x, 1.0, 0.001)
	assert_eq(stick.knob, Vector2(300, 300), "Knopf bleibt im Radius")


func test_dead_zone_swallows_small_movements() -> void:
	var stick: TouchJoystick = TouchJoystick.new(RADIUS, 0.2)
	stick.press(Vector2.ZERO)
	stick.drag(Vector2(10, 5))
	assert_eq(stick.get_output(), Vector2.ZERO)


func test_output_starts_softly_after_dead_zone() -> void:
	var stick: TouchJoystick = TouchJoystick.new(RADIUS, 0.2)
	stick.press(Vector2.ZERO)
	stick.drag(Vector2(0, -60))
	assert_almost_eq(stick.get_output().y, -0.5, 0.001)


func test_release_resets() -> void:
	var stick: TouchJoystick = TouchJoystick.new(RADIUS)
	stick.press(Vector2.ZERO)
	stick.drag(Vector2(80, 0))
	stick.release()
	assert_eq(stick.get_output(), Vector2.ZERO)


func test_key_hints_in_texts_name_the_touch_buttons() -> void:
	TranslationServer.set_locale("de")
	assert_eq(TouchControls.replace_key_hints("Nimm ihn mit [E] an."), "Nimm ihn mit „Benutzen“ an.")


func test_key_hints_are_removed_for_touch() -> void:
	assert_eq(TouchControls.strip_key_hint("[E] Krone konstruieren"), "Krone konstruieren")
	assert_eq(TouchControls.strip_key_hint("Bereit"), "Bereit")

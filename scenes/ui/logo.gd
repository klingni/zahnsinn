class_name GameLogo
extends Control
## Gezeichneter Spieltitel: tanzende Buchstaben mit dicker Kontur und dem
## Zahn-Maskottchen davor. Der Text kommt aus der Übersetzung.

const FONT: Font = preload("res://scenes/ui/font_heavy.tres")
const MASCOT: Texture2D = preload("res://textures/ui/mascot.svg")
const FONT_SIZE: int = 92
const OUTLINE_SIZE: int = 30
const LETTER_GAP: float = 1.0
const DROP: Vector2 = Vector2(0, 7)
const MASCOT_HEIGHT: float = 128.0
const MASCOT_TILT: float = -0.12
## Neigung (rad) und Höhenversatz (px) wiederholen sich über die Buchstaben.
const TILTS: Array[float] = [-0.07, 0.05, -0.04, 0.06, -0.05, 0.04, -0.03, 0.07]
const OFFSETS: Array[float] = [0.0, -7.0, 3.0, -4.0, 5.0, -6.0, 2.0, -3.0]
const COLOR_FILL: Color = Color(1.0, 0.98, 0.93)
const COLOR_OUTLINE: Color = Color(0.13, 0.27, 0.31)
const COLOR_DROP: Color = Color(0.95, 0.5, 0.52)


func _draw() -> void:
	var text: String = tr("START_TITLE")
	var widths: PackedFloat32Array = PackedFloat32Array()
	var total: float = MASCOT_HEIGHT * 0.8
	for letter: String in text:
		var width: float = FONT.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + LETTER_GAP
		widths.append(width)
		total += width
	var x: float = (size.x - total) * 0.5
	var baseline: float = size.y * 0.5 + FONT_SIZE * 0.36
	var mascot_size: Vector2 = Vector2(MASCOT_HEIGHT * MASCOT.get_width() / MASCOT.get_height(), MASCOT_HEIGHT)
	draw_set_transform(Vector2(x + mascot_size.x * 0.4, size.y * 0.5), MASCOT_TILT)
	draw_texture_rect(MASCOT, Rect2(-mascot_size * 0.5, mascot_size), false)
	x += MASCOT_HEIGHT * 0.8
	# Erst alle Konturen, dann alle Füllungen – so überdecken sich Nachbarn nicht.
	for pass_index: int in 3:
		var pen: float = x
		for i: int in text.length():
			var pivot: Vector2 = Vector2(pen + widths[i] * 0.5, baseline + OFFSETS[i % OFFSETS.size()])
			draw_set_transform(pivot + (DROP if pass_index == 0 else Vector2.ZERO), TILTS[i % TILTS.size()])
			var origin: Vector2 = Vector2(-widths[i] * 0.5, 0)
			if pass_index < 2:
				draw_string_outline(FONT, origin, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, OUTLINE_SIZE,
					COLOR_DROP if pass_index == 0 else COLOR_OUTLINE)
			else:
				draw_string(FONT, origin, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, COLOR_FILL)
			pen += widths[i]
	draw_set_transform(Vector2.ZERO)

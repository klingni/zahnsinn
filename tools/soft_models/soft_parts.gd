class_name SoftParts
extends RefCounted
## Farben und wiederkehrende Bauteile der runden Modelle (Werkbank, Bildschirm,
## Lampe, Tasse, Augen …). Alle Funktionen fügen dem Baukasten Teile hinzu.

const MATTE: StringName = SoftMeshBuilder.MATTE
const GLOSS: StringName = SoftMeshBuilder.GLOSS
const WOOD: StringName = SoftMeshBuilder.WOOD
const GLASS_KIND: StringName = SoftMeshBuilder.GLASS
const GLOW: StringName = SoftMeshBuilder.GLOW

const CREAM: Color = Color(1.0, 0.95, 0.84)
const WHITE: Color = Color(1.0, 0.99, 0.96)
const PETROL: Color = Color(0.13, 0.27, 0.33)
const STEEL: Color = Color(0.78, 0.82, 0.86)
const BRASS: Color = Color(0.98, 0.78, 0.36)
const HONEY: Color = Color(0.9, 0.66, 0.38)
const CARDBOARD: Color = Color(0.87, 0.66, 0.42)
const PLASTER: Color = Color(1.0, 0.93, 0.72)
const STONE: Color = Color(0.95, 0.78, 0.48)
const GUM: Color = Color(0.95, 0.5, 0.52)
const MINT: Color = Color(0.42, 0.76, 0.67)
const MINT_DARK: Color = Color(0.2, 0.5, 0.47)
const LEAF: Color = Color(0.42, 0.72, 0.38)
const GLASS: Color = Color(0.85, 0.95, 1.0, 0.32)
const WATER: Color = Color(0.3, 0.68, 0.95, 0.75)
const LED: Color = Color(0.55, 1.0, 0.6)
const SCREEN: Color = Color(0.13, 0.33, 0.42)
const SCREEN_LIGHT: Color = Color(0.5, 0.88, 0.92)

const BENCH_HEIGHT: float = 0.9
const DESK_HEIGHT: float = 0.75
const TOP_THICKNESS: float = 0.07


static func at(x: float, y: float, z: float, rotation: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rotation * PI / 180.0), Vector3(x, y, z))


## Laborwerkbank: bauchiger Korpus, dicke Holzplatte, Türen mit Messingknöpfen.
static func bench(b: SoftMeshBuilder, width: float, accent: Color, depth: float = 0.7) -> void:
	b.contact(Vector2(width - 0.04, depth - 0.02), 0.16, Vector3(0, 0.006, 0), 0.5)
	b.box(Vector3(width - 0.14, 0.12, depth - 0.14), 0.03, at(0, 0.06, -0.01), PETROL, MATTE, 1)
	b.box(Vector3(width - 0.05, 0.74, depth - 0.07), 0.05, at(0, 0.47, -0.015), CREAM)
	var door_width: float = (width - 0.17) * 0.5
	var front: float = depth * 0.5 - 0.045
	for side: float in [-1.0, 1.0]:
		var x: float = side * (door_width * 0.5 + 0.012)
		b.box(Vector3(door_width, 0.6, 0.05), 0.024, at(x, 0.46, front), accent, GLOSS)
		b.box(Vector3(door_width - 0.13, 0.46, 0.03), 0.006, at(x, 0.46, front + 0.019), accent.lerp(WHITE, 0.12), MATTE, 1)
		b.ball(Vector3(0.028, 0.028, 0.024), at(x - side * (door_width * 0.5 - 0.035), 0.6, front + 0.045), BRASS, GLOSS, 10)
	b.box(Vector3(width, TOP_THICKNESS, depth), 0.032, at(0, BENCH_HEIGHT - TOP_THICKNESS * 0.5, 0), HONEY, WOOD, 3, 0.3)


## Schreibtisch: Holzplatte auf zwei runden Wangen, Sichtblende hinten.
static func desk(b: SoftMeshBuilder, width: float, accent: Color, depth: float = 0.7) -> void:
	var leg_height: float = DESK_HEIGHT - TOP_THICKNESS * 0.5
	for side: float in [-1.0, 1.0]:
		var x: float = side * (width * 0.5 - 0.07)
		b.contact(Vector2(0.1, depth - 0.08), 0.12, Vector3(x, 0.006, 0), 0.45)
		b.box(Vector3(0.09, leg_height, depth - 0.08), 0.04, at(x, leg_height * 0.5, 0), accent, GLOSS)
	b.box(Vector3(width - 0.16, 0.38, 0.05), 0.02, at(0, 0.48, -depth * 0.5 + 0.08), accent.lerp(WHITE, 0.15), MATTE, 1)
	b.box(Vector3(width, TOP_THICKNESS, depth), 0.032, at(0, DESK_HEIGHT - TOP_THICKNESS * 0.5, 0), HONEY, WOOD, 3, 0.3)


## Bildschirm mit Fuß; Rückgabe: Mitte der Bildfläche für weitere Teile.
static func monitor(b: SoftMeshBuilder, base: Transform3D, width: float, height: float, body: Color = CREAM) -> Transform3D:
	b.contact(Vector2(0.16, 0.1), 0.04, base.origin + Vector3(0, 0.003, 0), 0.35)
	b.cylinder(0.1, 0.085, 0.02, 0.008, base * Transform3D(Basis.from_scale(Vector3(1, 1, 0.7)), Vector3.ZERO), body, GLOSS, 16)
	b.box(Vector3(0.05, 0.16, 0.035), 0.015, base * at(0, 0.08, -0.025), body, GLOSS, 1)
	var center: Transform3D = base * at(0, 0.12 + height * 0.5, 0)
	b.box(Vector3(width, height, 0.05), 0.024, center, body, GLOSS)
	b.box(Vector3(width - 0.05, height - 0.05, 0.012), 0.005, center * at(0, 0, 0.022), SCREEN, GLOW, 1, 0.0)
	return center * at(0, 0, 0.029)


static func keyboard(b: SoftMeshBuilder, base: Transform3D) -> void:
	b.box(Vector3(0.4, 0.025, 0.14), 0.011, base * at(0, 0.013, 0), CREAM, GLOSS, 1)
	for row: int in 3:
		for column: int in 8:
			b.box(Vector3(0.037, 0.012, 0.029), 0.004, base * at(-0.154 + column * 0.044, 0.029, -0.038 + row * 0.037),
				GUM if row == 0 and column == 7 else WHITE, MATTE, 1, 0.35)


## Gelenkarm-Lampe mit leuchtender Unterseite.
static func lamp(b: SoftMeshBuilder, base: Transform3D, color: Color, height: float = 0.45, reach: float = 0.25) -> void:
	b.contact(Vector2(0.12, 0.12), 0.04, base.origin + Vector3(0, 0.003, 0), 0.35)
	b.cylinder(0.075, 0.06, 0.03, 0.012, base, color, GLOSS, 16)
	b.cylinder(0.012, 0.012, height, 0.003, base, STEEL, GLOSS, 8)
	b.ball(Vector3.ONE * 0.024, base * at(0, height, 0), BRASS, GLOSS, 10)
	b.cylinder(0.011, 0.011, reach, 0.003, base * at(0, height, 0, Vector3(90, 0, 0)), STEEL, GLOSS, 8)
	b.lathe(PackedVector2Array([Vector2(0.095, -0.075), Vector2(0.1, -0.066), Vector2(0.085, -0.03), Vector2(0.045, 0.015),
		Vector2(0.024, 0.035), Vector2(0, 0.038)]), base * at(0, height, reach), color, GLOSS, 16)
	b.ball(Vector3(0.088, 0.022, 0.088), base * at(0, height - 0.068, reach), Color(1.0, 0.95, 0.8), GLOW, 12, 0.0)


static func mug(b: SoftMeshBuilder, base: Transform3D, color: Color) -> void:
	b.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.04, 0.012), Vector2(0.041, 0.085),
		Vector2(0.038, 0.092), Vector2(0.033, 0.086), Vector2(0.032, 0.075)]), base, color, GLOSS, 14)
	b.cylinder(0.033, 0.033, 0.006, 0.002, base * at(0, 0.07, 0), Color(0.36, 0.2, 0.12), GLOSS, 12, 0.0)
	var handle: PackedVector3Array = PackedVector3Array()
	for i: int in 9:
		var angle: float = PI * (0.5 - i / 8.0)
		handle.append(Vector3(0.038 + cos(angle) * 0.028, 0.047 + sin(angle) * 0.024, 0))
	b.tube(handle, 0.007, base, color, GLOSS, 7)


static func status_light(b: SoftMeshBuilder, base: Transform3D, color: Color = LED) -> void:
	b.cylinder(0.026, 0.022, 0.03, 0.008, base, PETROL, MATTE, 10)
	b.ball(Vector3(0.022, 0.03, 0.022), base * at(0, 0.042, 0), color, GLOW, 10, 0.0)


## Augenpaar; `base` zeigt mit +Z nach vorn, die Pupillen schielen leicht.
static func eyes(b: SoftMeshBuilder, base: Transform3D, distance: float, radius: float) -> void:
	for side: float in [-1.0, 1.0]:
		b.ball(Vector3(radius, radius, radius * 0.4), base * at(side * distance * 0.5, 0, 0), WHITE, GLOSS, 14, 0.0)
		b.ball(Vector3(radius * 0.45, radius * 0.5, radius * 0.2),
			base * at(side * (distance * 0.5 - radius * 0.15), 0, radius * 0.34), PETROL, GLOSS, 10, 0.0)
		b.ball(Vector3.ONE * radius * 0.13, base * at(side * (distance * 0.5 - radius * 0.15) - radius * 0.14, radius * 0.17, radius * 0.5),
			WHITE, GLOW, 6, 0.0)


## Lächelnder Mund aus kleinen Kugeln.
static func smile(b: SoftMeshBuilder, base: Transform3D, width: float, color: Color = PETROL) -> void:
	for i: int in 7:
		var t: float = (i - 3) / 3.0
		b.ball(Vector3(width * 0.11, width * 0.07, 0.006), base * at(t * width * 0.45, t * t * width * 0.16, 0), color, MATTE, 6, 0.0)


## Backenzahn-Symbol, `size` = Höhe.
static func tooth(b: SoftMeshBuilder, base: Transform3D, size: float, color: Color, kind: StringName = MATTE) -> void:
	var depth: float = size * 0.25
	b.box(Vector3(size * 0.8, size * 0.55, depth), size * 0.24, base * at(0, size * 0.2, 0), color, kind, 2, 0.0)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(size * 0.28, size * 0.62, depth * 0.9), size * 0.11,
			base * at(side * size * 0.23, -size * 0.18, 0, Vector3(0, 0, side * 8.0)), color, kind, 1, 0.0)


## Kleines Zahnkranz-Modell aus Gips.
static func jaw_model(b: SoftMeshBuilder, base: Transform3D, color: Color) -> void:
	b.box(Vector3(0.095, 0.03, 0.08), 0.012, base * at(0, 0.015, 0), color, MATTE, 1, 0.35)
	for i: int in 7:
		var angle: float = PI * i / 6.0
		b.ball(Vector3(0.011, 0.012, 0.01), base * at(cos(angle) * 0.034, 0.034, 0.022 - sin(angle) * 0.045), color.lightened(0.2),
			MATTE, 6, 0.0)


static func bottle(b: SoftMeshBuilder, base: Transform3D, body: Color, cap: Color, height: float = 0.16) -> void:
	b.contact(Vector2(0.06, 0.06), 0.03, base.origin + Vector3(0, 0.003, 0), 0.3)
	b.cylinder(0.038, 0.035, height, 0.013, base, body, GLOSS, 14)
	b.cylinder(0.02, 0.018, 0.03, 0.005, base * at(0, height, 0), cap, GLOSS, 10)
	b.box(Vector3(0.05, height * 0.4, 0.012), 0.005, base * at(0, height * 0.48, 0.034), WHITE, MATTE, 1, 0.0)

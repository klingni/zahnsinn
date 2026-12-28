class_name StationModels
extends RefCounted
## Alle Stationsmodelle. Ursprung = Bodenmitte, Vorderseite = +Z.
## Wo Werkstücke liegen (SlotAnchor der Station), bleibt die Platte frei.

const SKY: Color = Color(0.42, 0.68, 0.92)
const LILAC: Color = Color(0.67, 0.55, 0.88)
const YELLOW: Color = Color(1.0, 0.77, 0.3)
const EMBER: Color = Color(0.91, 0.32, 0.25)
const ROSE: Color = Color(0.95, 0.58, 0.68)
const TEAL: Color = Color(0.25, 0.66, 0.7)
const AQUA: Color = Color(0.5, 0.83, 0.85)
const BLUE: Color = Color(0.36, 0.55, 0.82)
const CARAMEL: Color = Color(0.82, 0.55, 0.36)
const SLATE: Color = Color(0.53, 0.6, 0.76)
const ORANGE: Color = Color(1.0, 0.58, 0.2)
const LAVENDER: Color = Color(0.76, 0.7, 0.95)
const VIOLET_LIGHT: Color = Color(0.66, 0.42, 1.0)
const GLOW_WARM: Color = Color(1.0, 0.62, 0.2)
const SACK: Color = Color(0.93, 0.82, 0.64)


static func intake() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.DESK_HEIGHT
	SoftParts.desk(b, 1.2, SKY)
	var screen: Transform3D = SoftParts.monitor(b, _at(-0.12, h, -0.19), 0.54, 0.34)
	# Posteingang: Umschläge untereinander, der oberste ist neu
	for i: int in 4:
		var y: float = 0.1 - i * 0.066
		b.box(Vector3(0.05, 0.036, 0.004), 0.002, screen * _at(-0.19, y, 0), SoftParts.GUM if i == 0 else SoftParts.CREAM,
			SoftParts.GLOW, 1, 0.0)
		b.box(Vector3(0.3 - (i % 2) * 0.07, 0.016, 0.004), 0.002, screen * _at(0.03 - (i % 2) * 0.035, y, 0),
			SoftParts.SCREEN_LIGHT, SoftParts.GLOW, 1, 0.0)
	SoftParts.keyboard(b, _at(-0.14, h, 0.08))
	b.ball(Vector3(0.028, 0.02, 0.042), _at(0.12, h + 0.008, 0.1), SoftParts.CREAM, SoftParts.GLOSS, 10)
	# Postkorb mit Auftragszetteln
	b.contact(Vector2(0.18, 0.18), 0.04, Vector3(-0.47, h + 0.003, 0.06), 0.35)
	b.box(Vector3(0.21, 0.05, 0.23), 0.02, _at(-0.47, h + 0.025, 0.06), SKY.darkened(0.15), SoftParts.GLOSS)
	for i: int in 3:
		b.box(Vector3(0.16, 0.008, 0.19), 0.003, _at(-0.47, h + 0.054 + i * 0.009, 0.06, Vector3(0, i * 9.0 - 8.0, 0)),
			SoftParts.WHITE if i != 1 else SoftParts.PLASTER, SoftParts.MATTE, 1, 0.0)
	# Rotes Telefon für die Eilaufträge
	var phone: Transform3D = _at(0.44, h, -0.17, Vector3(0, -14, 0))
	b.contact(Vector2(0.16, 0.12), 0.04, phone.origin + Vector3(0, 0.003, 0), 0.4)
	b.box(Vector3(0.19, 0.07, 0.17), 0.03, phone * _at(0, 0.035, 0), EMBER, SoftParts.GLOSS)
	b.cylinder(0.05, 0.046, 0.018, 0.006, phone * _at(0, 0.064, 0.025, Vector3(14, 0, 0)), SoftParts.WHITE, SoftParts.GLOSS, 14, 0.0)
	b.box(Vector3(0.21, 0.035, 0.045), 0.016, phone * _at(0, 0.115, -0.045), EMBER, SoftParts.GLOSS)
	for side: float in [-1.0, 1.0]:
		b.ball(Vector3(0.034, 0.028, 0.034), phone * _at(side * 0.085, 0.1, -0.045), EMBER, SoftParts.GLOSS, 10)
	_computer(b, _at(0.36, 0, -0.14))
	return b


static func cad() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.DESK_HEIGHT
	SoftParts.desk(b, 1.4, LILAC)
	# Links die Krone im Entwurf, rechts die Werkzeugleiste mit Messkurve
	var left: Transform3D = SoftParts.monitor(b, _at(-0.31, h, -0.17, Vector3(0, 11, 0)), 0.54, 0.36)
	for i: int in 5:
		b.box(Vector3(0.44, 0.003, 0.002), 0.001, left * _at(0, -0.12 + i * 0.06, 0), Color(0.22, 0.45, 0.53), SoftParts.GLOW, 1, 0.0)
	SoftParts.tooth(b, left * _at(0, 0, 0.006), 0.2, SoftParts.CREAM, SoftParts.GLOW)
	for spot: Vector2 in [Vector2(-0.08, 0.09), Vector2(0.08, 0.09), Vector2(-0.085, 0.0), Vector2(0.085, 0.0)]:
		b.ball(Vector3(0.012, 0.012, 0.006), left * _at(spot.x, spot.y, 0.03), SoftParts.GUM, SoftParts.GLOW, 8, 0.0)
	var right: Transform3D = SoftParts.monitor(b, _at(0.31, h, -0.17, Vector3(0, -11, 0)), 0.54, 0.36)
	for i: int in 6:
		b.box(Vector3(0.036, 0.036, 0.004), 0.002, right * _at(-0.2, 0.12 - i * 0.048, 0),
			[SoftParts.GUM, YELLOW, SoftParts.LED, SoftParts.SCREEN_LIGHT, LAVENDER, SoftParts.CREAM][i], SoftParts.GLOW, 1, 0.0)
	for i: int in 7:
		var bar: float = [0.06, 0.1, 0.16, 0.2, 0.15, 0.11, 0.07][i]
		b.box(Vector3(0.028, bar, 0.004), 0.002, right * _at(-0.1 + i * 0.045, -0.12 + bar * 0.5, 0), SoftParts.SCREEN_LIGHT,
			SoftParts.GLOW, 1, 0.0)
	SoftParts.keyboard(b, _at(-0.37, h, 0.14))
	# 3D-Maus und Tasse
	b.cylinder(0.05, 0.045, 0.018, 0.007, _at(0.33, h, 0.14), SoftParts.PETROL, SoftParts.GLOSS, 14)
	b.cylinder(0.034, 0.038, 0.035, 0.012, _at(0.33, h + 0.018, 0.14), LILAC, SoftParts.GLOSS, 14)
	SoftParts.mug(b, _at(0.58, h, 0.1), SoftParts.GUM)
	_computer(b, _at(-0.45, 0, -0.1))
	return b


## „Fräsident“: mit Zylinder und Fliege, die Fräskammer ist sein Mund.
static func milling() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(0.88, 0.78), 0.16, Vector3(0, 0.006, 0), 0.5)
	b.box(Vector3(0.8, 0.12, 0.7), 0.03, _at(0, 0.06, 0), SoftParts.PETROL, SoftParts.MATTE, 1)
	b.box(Vector3(0.9, 0.76, 0.8), 0.08, _at(0, 0.47, 0), SoftParts.CREAM, SoftParts.GLOSS, 3)
	b.box(Vector3(0.92, 0.72, 0.82), 0.12, _at(0, 1.17, 0), SoftParts.MINT, SoftParts.GLOSS, 4)
	# Fräskammer mit Rohling und Spindel hinter Glas
	var front: float = 0.41
	b.box(Vector3(0.64, 0.42, 0.06), 0.028, _at(0, 1.13, front), SoftParts.CREAM, SoftParts.GLOSS)
	b.box(Vector3(0.55, 0.33, 0.03), 0.012, _at(0, 1.13, front + 0.022), SoftParts.PETROL, SoftParts.MATTE, 1, 0.0)
	b.cylinder(0.12, 0.12, 0.022, 0.006, _at(0, 1.08, front + 0.036, Vector3(90, 0, 0)), SoftParts.WHITE, SoftParts.MATTE, 20, 0.0)
	SoftParts.tooth(b, _at(0, 1.075, front + 0.062), 0.07, SoftParts.PLASTER.darkened(0.12))
	b.cylinder(0.026, 0.032, 0.09, 0.008, _at(0, 1.195, front + 0.055), SoftParts.STEEL, SoftParts.GLOSS, 12)
	b.cylinder(0.003, 0.009, 0.05, 0.002, _at(0, 1.15, front + 0.058), SoftParts.BRASS, SoftParts.GLOSS, 8)
	b.box(Vector3(0.55, 0.33, 0.012), 0.005, _at(0, 1.13, front + 0.09), SoftParts.GLASS, SoftParts.GLASS_KIND, 1, 0.0)
	SoftParts.eyes(b, _at(0, 1.42, front - 0.005), 0.24, 0.058)
	# Bedienfeld seitlich
	for i: int in 3:
		b.ball(Vector3(0.02, 0.02, 0.012), _at(0.385, 1.21 - i * 0.07, front - 0.005), [SoftParts.LED, YELLOW, EMBER][i],
			SoftParts.GLOW, 8, 0.0)
	# Ablage vorn
	b.box(Vector3(0.72, 0.045, 0.32), 0.02, _at(0, 0.8775, 0.52), SoftParts.HONEY, SoftParts.WOOD, 2, 0.3)
	# Fliege an der Ablagekante, darunter die Hemdknöpfe
	var tie: Transform3D = _at(0, 0.872, 0.685)
	for side: float in [-1.0, 1.0]:
		b.ball(Vector3(0.075, 0.048, 0.026), tie * _at(side * 0.075, 0, 0, Vector3(0, 0, side * 12.0)), EMBER, SoftParts.GLOSS, 12)
	b.ball(Vector3(0.026, 0.03, 0.03), tie * _at(0, 0, 0.011), EMBER.darkened(0.15), SoftParts.GLOSS, 10)
	for i: int in 3:
		b.ball(Vector3(0.018, 0.018, 0.012), _at(0, 0.6 - i * 0.14, front - 0.005), SoftParts.BRASS, SoftParts.GLOSS, 8)
	# Zylinder
	var hat: Transform3D = _at(-0.16, 1.515, -0.02, Vector3(0, 0, 7))
	b.cylinder(0.165, 0.165, 0.022, 0.01, hat, SoftParts.PETROL, SoftParts.GLOSS, 20)
	b.cylinder(0.105, 0.118, 0.17, 0.014, hat * _at(0, 0.015, 0), SoftParts.PETROL, SoftParts.GLOSS, 20)
	b.cylinder(0.109, 0.111, 0.035, 0.004, hat * _at(0, 0.022, 0), EMBER, SoftParts.MATTE, 20, 0.0)
	return b


static func finishing() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	SoftParts.bench(b, 1.2, YELLOW)
	# Absaugbox mit Sichtscheibe; das Rohr verschwindet in der Wand
	b.contact(Vector2(0.38, 0.3), 0.06, Vector3(0.31, h + 0.003, -0.1), 0.4)
	b.box(Vector3(0.42, 0.28, 0.34), 0.055, _at(0.31, h + 0.14, -0.12), SoftParts.CREAM, SoftParts.GLOSS, 3)
	b.box(Vector3(0.32, 0.17, 0.04), 0.018, _at(0.31, h + 0.12, 0.04), SoftParts.PETROL, SoftParts.MATTE, 1, 0.0)
	b.box(Vector3(0.36, 0.17, 0.012), 0.005, _at(0.31, h + 0.24, 0.1, Vector3(-38, 0, 0)), SoftParts.GLASS, SoftParts.GLASS_KIND, 1, 0.0)
	for i: int in 4:
		b.box(Vector3(0.05, 0.012, 0.01), 0.004, _at(0.22 + i * 0.062, h + 0.085, 0.062), SoftParts.STEEL, SoftParts.GLOSS, 1)
	b.cylinder(0.055, 0.055, 0.22, 0.01, _at(0.31, h + 0.26, -0.2), SoftParts.STEEL, SoftParts.GLOSS, 14)
	b.ball(Vector3.ONE * 0.06, _at(0.31, h + 0.49, -0.2), SoftParts.STEEL, SoftParts.GLOSS, 14)
	b.cylinder(0.055, 0.055, 0.26, 0.01, _at(0.31, h + 0.49, -0.2, Vector3(-90, 0, 0)), SoftParts.STEEL, SoftParts.GLOSS, 14)
	# Steuergerät mit Handstück
	b.contact(Vector2(0.14, 0.1), 0.04, Vector3(-0.32, h + 0.003, -0.22), 0.35)
	b.box(Vector3(0.17, 0.08, 0.13), 0.028, _at(-0.32, h + 0.04, -0.22), SoftParts.GUM, SoftParts.GLOSS)
	b.cylinder(0.02, 0.017, 0.018, 0.005, _at(-0.35, h + 0.045, -0.158, Vector3(90, 0, 0)), SoftParts.WHITE, SoftParts.GLOSS, 10, 0.0)
	b.cylinder(0.011, 0.016, 0.13, 0.005, _at(-0.275, h + 0.07, -0.21, Vector3(20, 0, -10)), SoftParts.STEEL, SoftParts.GLOSS, 10)
	# Fräser im Ständer
	b.box(Vector3(0.13, 0.03, 0.05), 0.012, _at(0.02, h + 0.015, -0.25), SoftParts.HONEY, SoftParts.WOOD, 1)
	for i: int in 4:
		b.cylinder(0.003, 0.003, 0.045, 0.001, _at(-0.025 + i * 0.03, h + 0.028, -0.25), SoftParts.STEEL, SoftParts.GLOSS, 6)
		b.ball(Vector3(0.007, 0.011, 0.007), _at(-0.025 + i * 0.03, h + 0.078, -0.25), [EMBER, SKY, YELLOW, SoftParts.MINT][i],
			SoftParts.MATTE, 6, 0.0)
	SoftParts.lamp(b, _at(-0.5, h, -0.24), YELLOW, 0.45, 0.28)
	return b


## „Sinter-Klaus“: rote Mütze, flauschiger Türrand, Bäckchen aus Glut.
static func sintering() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(0.98, 0.72), 0.16, Vector3(0, 0.006, 0), 0.5)
	b.box(Vector3(0.88, 0.12, 0.64), 0.03, _at(0, 0.06, 0), SoftParts.PETROL, SoftParts.MATTE, 1)
	b.box(Vector3(1.0, 0.76, 0.74), 0.08, _at(0, 0.47, 0), SoftParts.CREAM, SoftParts.GLOSS, 3)
	b.box(Vector3(1.02, 0.78, 0.78), 0.17, _at(0, 1.21, 0), EMBER, SoftParts.GLOSS, 5)
	var front: float = 0.385
	# Runde Ofentür mit Glutfenster
	b.cylinder(0.225, 0.215, 0.05, 0.018, _at(0, 1.14, front - 0.015, Vector3(90, 0, 0)), SoftParts.CREAM, SoftParts.GLOSS, 24, 0.0)
	b.cylinder(0.15, 0.15, 0.012, 0.004, _at(0, 1.14, front + 0.032, Vector3(90, 0, 0)), Color(0.85, 0.3, 0.1), SoftParts.GLOW, 20, 0.0)
	b.ball(Vector3(0.1, 0.09, 0.012), _at(0, 1.12, front + 0.042), GLOW_WARM, SoftParts.GLOW, 14, 0.0)
	b.ball(Vector3(0.055, 0.045, 0.01), _at(0, 1.1, front + 0.052), Color(1.0, 0.86, 0.45), SoftParts.GLOW, 12, 0.0)
	for i: int in 16:
		var angle: float = TAU * i / 16.0
		b.ball(Vector3.ONE * (0.046 if i % 2 == 0 else 0.04), _at(cos(angle) * 0.225, 1.14 + sin(angle) * 0.225, front + 0.012),
			SoftParts.WHITE, SoftParts.MATTE, 8, 0.1)
	b.box(Vector3(0.035, 0.15, 0.035), 0.016, _at(0.325, 1.14, front + 0.03), SoftParts.BRASS, SoftParts.GLOSS)
	SoftParts.eyes(b, _at(0, 1.46, front - 0.004), 0.24, 0.058)
	# Temperaturanzeige am Unterschrank, Ablage vorn
	b.box(Vector3(0.24, 0.12, 0.03), 0.014, _at(0.3, 0.68, 0.37), SoftParts.PETROL, SoftParts.GLOSS)
	for i: int in 4:
		b.box(Vector3(0.028, 0.055, 0.006), 0.003, _at(0.24 + i * 0.04, 0.68, 0.387), SoftParts.LED, SoftParts.GLOW, 1, 0.0)
	b.box(Vector3(1.1, 0.045, 0.32), 0.02, _at(0, 0.8775, 0.52), SoftParts.HONEY, SoftParts.WOOD, 2, 0.3)
	# Zipfelmütze mit Bommel
	var cap: Transform3D = _at(-0.24, 1.585, -0.02, Vector3(0, 0, 8))
	for i: int in 12:
		var angle: float = TAU * i / 12.0
		b.ball(Vector3.ONE * 0.046, cap * _at(cos(angle) * 0.13, 0.03, sin(angle) * 0.13), SoftParts.WHITE, SoftParts.MATTE, 8, 0.1)
	b.lathe(PackedVector2Array([Vector2(0.13, 0.03), Vector2(0.125, 0.08), Vector2(0.095, 0.14), Vector2(0.055, 0.19), Vector2(0, 0.215)]),
		cap, EMBER.darkened(0.12), SoftParts.MATTE, 18)
	b.ball(Vector3(0.075, 0.042, 0.045), cap * _at(0.07, 0.185, 0, Vector3(0, 0, -30)), EMBER.darkened(0.12), SoftParts.MATTE, 10)
	b.ball(Vector3.ONE * 0.05, cap * _at(0.15, 0.13, 0), SoftParts.WHITE, SoftParts.MATTE, 10, 0.1)
	return b


static func glazing() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	SoftParts.bench(b, 1.4, ROSE)
	# Keramikofen: Sockel, offene Brennkammer mit Glut, Haube am Hubarm
	var oven: Transform3D = _at(0.42, h, -0.08)
	b.contact(Vector2(0.38, 0.36), 0.06, oven.origin + Vector3(0, 0.003, 0), 0.4)
	b.box(Vector3(0.42, 0.17, 0.4), 0.06, oven * _at(0, 0.085, 0), SoftParts.CREAM, SoftParts.GLOSS, 3)
	b.cylinder(0.125, 0.12, 0.02, 0.008, oven * _at(0, 0.165, 0.02), SoftParts.STEEL, SoftParts.GLOSS)
	b.cylinder(0.075, 0.06, 0.03, 0.01, oven * _at(0, 0.18, 0.02), GLOW_WARM, SoftParts.GLOW, 16, 0.0)
	b.box(Vector3(0.09, 0.36, 0.07), 0.03, oven * _at(0, 0.28, -0.16), SoftParts.STEEL, SoftParts.GLOSS)
	b.lathe(PackedVector2Array([Vector2(0.12, 0.26), Vector2(0.165, 0.265), Vector2(0.175, 0.285), Vector2(0.17, 0.4), Vector2(0.14, 0.455),
		Vector2(0.08, 0.485), Vector2(0, 0.49)]), oven * _at(0, 0, 0.0), ROSE, SoftParts.GLOSS)
	b.ball(Vector3(0.03, 0.022, 0.03), oven * _at(0, 0.495, 0), SoftParts.BRASS, SoftParts.GLOSS, 10)
	b.box(Vector3(0.18, 0.075, 0.016), 0.007, oven * _at(-0.06, 0.09, 0.197), SoftParts.PETROL, SoftParts.GLOSS, 1)
	for i: int in 3:
		b.box(Vector3(0.03, 0.03, 0.006), 0.003, oven * _at(-0.11 + i * 0.045, 0.09, 0.206), GLOW_WARM, SoftParts.GLOW, 1, 0.0)
	b.cylinder(0.026, 0.022, 0.02, 0.006, oven * _at(0.13, 0.09, 0.19, Vector3(90, 0, 0)), SoftParts.BRASS, SoftParts.GLOSS, 12, 0.0)
	# Malfarben auf der Palette
	b.contact(Vector2(0.2, 0.14), 0.03, Vector3(0.02, h + 0.003, -0.15), 0.3)
	b.box(Vector3(0.24, 0.018, 0.17), 0.008, _at(0.02, h + 0.01, -0.15, Vector3(0, 8, 0)), SoftParts.WHITE, SoftParts.GLOSS, 1)
	for i: int in 6:
		b.ball(Vector3(0.022, 0.01, 0.02), _at(-0.05 + (i % 3) * 0.066, h + 0.021, -0.185 + (i / 3) * 0.065),
			[Color(1, 0.9, 0.62), Color(0.9, 0.62, 0.36), Color(0.62, 0.38, 0.26), ROSE, Color(0.6, 0.72, 0.95), SoftParts.WHITE.darkened(0.08)][i],
			SoftParts.GLOSS, 8, 0.0)
	# Pinselbecher
	SoftParts.mug(b, _at(-0.27, h, -0.21, Vector3(0, 150, 0)), SKY)
	for i: int in 3:
		var brush: Transform3D = _at(-0.27, h + 0.05, -0.21, Vector3(i * 9.0 - 9.0, 0, i * 12.0 - 12.0))
		b.cylinder(0.005, 0.004, 0.14, 0.001, brush, [EMBER, SoftParts.HONEY, SoftParts.MINT][i], SoftParts.GLOSS, 6)
		b.ball(Vector3(0.008, 0.02, 0.008), brush * _at(0, 0.152, 0), Color(0.45, 0.28, 0.18), SoftParts.MATTE, 6, 0.0)
	SoftParts.lamp(b, _at(-0.58, h, -0.24), ROSE, 0.42, 0.25)
	return b


static func shipping() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	SoftParts.bench(b, 1.4, TEAL)
	_parcel(b, _at(0.44, h, -0.12, Vector3(0, -6, 0)), Vector3(0.34, 0.21, 0.28))
	_parcel(b, _at(0.42, h + 0.21, -0.12, Vector3(0, 13, 0)), Vector3(0.22, 0.15, 0.2))
	# Etikettendrucker, der gerade einen Lieferschein ausgibt
	b.contact(Vector2(0.16, 0.13), 0.04, Vector3(0.1, h + 0.003, -0.18), 0.35)
	b.box(Vector3(0.2, 0.11, 0.17), 0.04, _at(0.1, h + 0.055, -0.18), SoftParts.CREAM, SoftParts.GLOSS)
	b.box(Vector3(0.12, 0.008, 0.12), 0.003, _at(0.1, h + 0.045, -0.055, Vector3(18, 0, 0)), SoftParts.WHITE, SoftParts.MATTE, 1, 0.0)
	b.ball(Vector3(0.01, 0.008, 0.01), _at(0.16, h + 0.11, -0.13), SoftParts.LED, SoftParts.GLOW, 8, 0.0)
	# Klebeband
	b.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.056, 0.002), Vector2(0.058, 0.01), Vector2(0.058, 0.046), Vector2(0.055, 0.052),
		Vector2(0.03, 0.052), Vector2(0.03, 0.0)]), _at(0.59, h, 0.19), SoftParts.GUM, SoftParts.GLOSS, 16)
	# Stempel mit Kissen
	b.box(Vector3(0.1, 0.018, 0.075), 0.007, _at(0.3, h + 0.009, 0.2), SoftParts.PETROL, SoftParts.MATTE, 1)
	b.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.028, 0.001), Vector2(0.03, 0.012), Vector2(0.012, 0.028), Vector2(0.014, 0.05),
		Vector2(0.02, 0.062), Vector2(0.012, 0.075), Vector2(0, 0.077)]), _at(0.3, h + 0.018, 0.2), SoftParts.HONEY, SoftParts.WOOD, 12)
	SoftParts.lamp(b, _at(-0.56, h, -0.24), TEAL, 0.45, 0.28)
	return b


## „Keimfrei-Karla“: Tauchbad mit Augen und offenem Glasdeckel.
static func disinfection() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	SoftParts.bench(b, 1.0, AQUA)
	b.contact(Vector2(0.44, 0.26), 0.06, Vector3(0.2, h + 0.003, -0.14), 0.4)
	b.box(Vector3(0.48, 0.18, 0.3), 0.06, _at(0.2, h + 0.09, -0.14), SoftParts.WHITE, SoftParts.GLOSS, 3)
	b.box(Vector3(0.4, 0.02, 0.22), 0.009, _at(0.2, h + 0.176, -0.14), Color(0.25, 0.8, 0.75, 0.9), SoftParts.GLASS_KIND, 1, 0.0)
	for bubble: Vector3 in [Vector3(0.08, 0.02, -0.1), Vector3(0.13, 0.014, -0.17), Vector3(0.28, 0.022, -0.12), Vector3(0.34, 0.015, -0.18)]:
		b.ball(Vector3.ONE * bubble.y, _at(bubble.x, h + 0.19, bubble.z), SoftParts.WHITE, SoftParts.GLOSS, 8, 0.0)
	b.box(Vector3(0.46, 0.24, 0.018), 0.008, _at(0.2, h + 0.3, -0.3, Vector3(-14, 0, 0)), Color(0.75, 0.95, 0.97, 0.45),
		SoftParts.GLASS_KIND, 1, 0.0)
	SoftParts.eyes(b, _at(0.27, h + 0.11, 0.008), 0.12, 0.034)
	SoftParts.smile(b, _at(0.27, h + 0.055, 0.012), 0.07)
	# Sprühflasche
	SoftParts.bottle(b, _at(-0.36, h, -0.18), SKY, SoftParts.WHITE, 0.17)
	b.box(Vector3(0.04, 0.035, 0.085), 0.014, _at(-0.36, h + 0.205, -0.165), SoftParts.WHITE, SoftParts.GLOSS, 1)
	# Papierrolle, stehend
	b.contact(Vector2(0.09, 0.09), 0.03, Vector3(-0.18, h + 0.003, -0.23), 0.35)
	b.cylinder(0.055, 0.055, 0.2, 0.01, _at(-0.18, h, -0.23), SoftParts.WHITE, SoftParts.MATTE, 16)
	# Küchenwecker
	b.cylinder(0.045, 0.04, 0.03, 0.01, _at(-0.36, h, 0.12), SoftParts.CREAM, SoftParts.GLOSS, 14)
	b.ball(Vector3(0.042, 0.036, 0.042), _at(-0.36, h + 0.035, 0.12), YELLOW, SoftParts.GLOSS, 14)
	b.box(Vector3(0.012, 0.012, 0.05), 0.005, _at(-0.36, h + 0.072, 0.12, Vector3(0, 35, 0)), EMBER, SoftParts.GLOSS, 1)
	return b


static func plaster() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	SoftParts.bench(b, 1.2, SoftParts.MINT)
	for spot: Vector2 in [Vector2(-0.45, -0.2), Vector2(-0.19, -0.21)]:
		b.contact(Vector2(0.18, 0.14), 0.05, Vector3(spot.x, h + 0.003, spot.y), 0.4)
	_sack(b, _at(-0.45, h, -0.2, Vector3(0, 12, 0)), YELLOW)
	_sack(b, _at(-0.19, h, -0.21, Vector3(0, -8, 0)).scaled_local(Vector3.ONE * 0.88), SKY)
	_mixer(b, _at(0.47, h, -0.19, Vector3(0, -8, 0)))
	_vibrator(b, _at(0.19, h, -0.14, Vector3(0, -4, 0)))
	# Gipskleckse: ohne die ist es kein Gipsplatz
	for blob: Vector3 in [Vector3(0.24, 0.021, 0.16), Vector3(0.29, 0.013, 0.2), Vector3(-0.05, 0.018, 0.27), Vector3(-0.33, 0.012, -0.05)]:
		b.ball(Vector3(blob.y, 0.005, blob.y * 0.8), _at(blob.x, h, blob.z), SoftParts.PLASTER, SoftParts.MATTE, 8, 0.0)
	return b


## Lose Werkzeuge des Gipsplatzes – beim Arbeiten in 3D werden sie ausgeblendet.
static func plaster_tools() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	_measuring_cylinder(b, _at(-0.03, h, -0.2))
	_scale(b, _at(0.45, h, 0.17, Vector3(0, -10, 0)))
	_mixer_cup(b, _at(0.47, h, -0.19, Vector3(0, -8, 0)))
	_vibrator_tray(b, _at(0.19, h, -0.14, Vector3(0, -4, 0)))
	return b


## „Trimm-dich 2000“: sportlich mit Schweißband.
static func trimmer() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	SoftParts.bench(b, 1.2, BLUE)
	var body: Transform3D = _at(0.2, h, -0.13)
	b.contact(Vector2(0.42, 0.32), 0.06, body.origin + Vector3(0, 0.003, 0), 0.4)
	# Rundes Gehäuse mit Schweißband
	var drum: Transform3D = body * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.74)), Vector3.ZERO)
	b.cylinder(0.215, 0.215, 0.42, 0.1, drum, BLUE, SoftParts.GLOSS, 28)
	b.cylinder(0.222, 0.222, 0.06, 0.012, drum * _at(0, 0.275, 0), EMBER, SoftParts.MATTE, 28, 0.0)
	b.cylinder(0.226, 0.226, 0.02, 0.006, drum * _at(0, 0.295, 0), SoftParts.WHITE, SoftParts.MATTE, 28, 0.0)
	# Schleifscheibe mit Spritzschutz und Auflagetisch
	b.cylinder(0.145, 0.145, 0.03, 0.01, body * _at(0, 0.145, 0.15, Vector3(90, 0, 0)), SoftParts.CREAM, SoftParts.GLOSS, 24, 0.0)
	b.cylinder(0.12, 0.12, 0.018, 0.005, body * _at(0, 0.145, 0.172, Vector3(90, 0, 0)), Color(0.62, 0.66, 0.72), SoftParts.MATTE, 24, 0.0)
	b.cylinder(0.035, 0.03, 0.02, 0.008, body * _at(0, 0.145, 0.185, Vector3(90, 0, 0)), SoftParts.BRASS, SoftParts.GLOSS, 14, 0.0)
	b.box(Vector3(0.32, 0.1, 0.012), 0.005, body * _at(0, 0.245, 0.235), SoftParts.GLASS, SoftParts.GLASS_KIND, 1, 0.0)
	b.box(Vector3(0.34, 0.03, 0.17), 0.013, body * _at(0, 0.055, 0.245, Vector3(6, 0, 0)), SoftParts.STEEL, SoftParts.GLOSS)
	for drop: Vector2 in [Vector2(-0.1, 0.27), Vector2(0.06, 0.29), Vector2(0.12, 0.24)]:
		b.ball(Vector3(0.018, 0.006, 0.014), body * _at(drop.x, 0.072, drop.y), SoftParts.WATER, SoftParts.GLASS_KIND, 8, 0.0)
	# Wasserschlauch von oben
	var hose: PackedVector3Array = PackedVector3Array()
	for i: int in 15:
		var t: float = i / 14.0
		hose.append(Vector3(0.1 + sin(t * PI) * 0.17, 0.4 - t * 0.38 + sin(t * PI) * 0.1, -0.05 - t * 0.08))
	b.tube(hose, 0.017, body, SKY, SoftParts.GLOSS, 8)
	SoftParts.status_light(b, _at(-0.09, h, 0.06))
	for i: int in 3:
		SoftParts.jaw_model(b, _at(-0.47 + i * 0.125, h, -0.21, Vector3(0, i * 14.0 - 14.0, 0)), SoftParts.PLASTER if i != 1 else SoftParts.STONE)
	return b


static func model_bench() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	SoftParts.bench(b, 1.2, CARAMEL)
	# Fertiges Sägemodell
	SoftParts.jaw_model(b, _at(-0.22, h, -0.24, Vector3(0, -10, 0)), SoftParts.STONE)
	SoftParts.lamp(b, _at(0.46, h, -0.23), CARAMEL, 0.42, 0.24)
	return b


## Lose Geräte am Modellplatz; beim Arbeiten in 3D ersetzt sie das Minispiel.
static func model_tools() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	# Sägetisch mit Bügelsäge
	b.contact(Vector2(0.26, 0.2), 0.04, Vector3(0.12, h + 0.003, -0.02), 0.35)
	b.box(Vector3(0.3, 0.05, 0.24), 0.02, _at(0.12, h + 0.025, -0.02), SoftParts.STEEL, SoftParts.GLOSS)
	SoftParts.jaw_model(b, _at(0.12, h + 0.05, 0.0), SoftParts.STONE)
	var saw: Transform3D = _at(0.12, h + 0.12, -0.02, Vector3(0, 12, -7))
	b.box(Vector3(0.24, 0.02, 0.02), 0.009, saw * _at(0, 0.11, 0), EMBER, SoftParts.GLOSS, 1)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.02, 0.12, 0.02), 0.009, saw * _at(side * 0.11, 0.055, 0), EMBER, SoftParts.GLOSS, 1)
	b.box(Vector3(0.22, 0.012, 0.004), 0.001, saw, SoftParts.STEEL, SoftParts.GLOSS, 1)
	b.cylinder(0.017, 0.014, 0.1, 0.006, saw * _at(0.11, 0.03, 0, Vector3(0, 0, -90)), SoftParts.HONEY, SoftParts.WOOD, 10)
	# Pinbohrgerät
	var drill: Transform3D = _at(-0.44, h, -0.19)
	b.contact(Vector2(0.15, 0.18), 0.04, drill.origin + Vector3(0, 0.003, 0), 0.35)
	b.box(Vector3(0.17, 0.045, 0.2), 0.018, drill * _at(0, 0.023, 0.01), SoftParts.CREAM, SoftParts.GLOSS)
	b.box(Vector3(0.07, 0.26, 0.06), 0.026, drill * _at(0, 0.15, -0.06), SoftParts.CREAM, SoftParts.GLOSS)
	b.box(Vector3(0.1, 0.09, 0.16), 0.035, drill * _at(0, 0.265, 0), CARAMEL, SoftParts.GLOSS)
	b.cylinder(0.018, 0.024, 0.06, 0.006, drill * _at(0, 0.17, 0.04), SoftParts.STEEL, SoftParts.GLOSS, 10)
	b.cylinder(0.003, 0.005, 0.06, 0.001, drill * _at(0, 0.115, 0.04), SoftParts.BRASS, SoftParts.GLOSS, 6)
	b.cylinder(0.035, 0.035, 0.012, 0.004, drill * _at(0, 0.045, 0.04), SoftParts.WHITE, SoftParts.MATTE, 12)
	# Handstück zum Freilegen
	b.cylinder(0.012, 0.017, 0.15, 0.006, _at(0.4, h + 0.018, 0.2, Vector3(0, 25, 90)), SoftParts.STEEL, SoftParts.GLOSS, 10)
	return b


static func lab_scanner() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	SoftParts.bench(b, 1.2, SLATE)
	var body: Transform3D = _at(0.27, h, -0.11)
	b.contact(Vector2(0.42, 0.36), 0.06, body.origin + Vector3(0, 0.003, 0), 0.4)
	b.box(Vector3(0.46, 0.42, 0.38), 0.11, body * _at(0, 0.21, 0), SoftParts.CREAM, SoftParts.GLOSS, 4)
	# Scankammer mit Drehteller, Modell und Lichtstreifen
	b.box(Vector3(0.32, 0.25, 0.03), 0.014, body * _at(0, 0.2, 0.182), SoftParts.PETROL, SoftParts.MATTE, 1, 0.0)
	b.cylinder(0.085, 0.085, 0.014, 0.005, body * _at(0, 0.09, 0.2), SLATE, SoftParts.GLOSS, 16)
	SoftParts.jaw_model(b, body * _at(0, 0.104, 0.2), SoftParts.STONE)
	for i: int in 3:
		b.box(Vector3(0.2 - i * 0.045, 0.01, 0.006), 0.003, body * _at(0, 0.295 - i * 0.026, 0.198), Color(0.4, 0.9, 1.0), SoftParts.GLOW, 1, 0.0)
	b.ball(Vector3(0.014, 0.014, 0.008), body * _at(0.18, 0.36, 0.165), SoftParts.LED, SoftParts.GLOW, 8, 0.0)
	b.box(Vector3(0.28, 0.02, 0.16), 0.009, body * _at(0, 0.424, 0), SLATE, SoftParts.GLOSS, 1)
	var screen: Transform3D = SoftParts.monitor(b, _at(-0.38, h, -0.2, Vector3(0, 12, 0)), 0.38, 0.26, SLATE.lightened(0.35))
	SoftParts.tooth(b, screen * _at(-0.05, 0, 0.004), 0.12, SoftParts.SCREEN_LIGHT, SoftParts.GLOW)
	for i: int in 3:
		b.box(Vector3(0.07, 0.014, 0.004), 0.002, screen * _at(0.1, 0.05 - i * 0.04, 0), SoftParts.CREAM, SoftParts.GLOW, 1, 0.0)
	return b


static func printer() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	SoftParts.bench(b, 1.2, SoftParts.PETROL.lightened(0.22))
	var body: Transform3D = _at(0.3, h, -0.11)
	b.contact(Vector2(0.4, 0.4), 0.06, body.origin + Vector3(0, 0.003, 0), 0.4)
	b.box(Vector3(0.44, 0.19, 0.42), 0.06, body * _at(0, 0.095, 0), SoftParts.CREAM, SoftParts.GLOSS, 3)
	b.box(Vector3(0.32, 0.03, 0.28), 0.012, body * _at(0, 0.2, 0), SoftParts.PETROL, SoftParts.MATTE, 1)
	# Bauplattform mit hängender Schiene an der Säule
	b.box(Vector3(0.06, 0.34, 0.05), 0.02, body * _at(0, 0.36, -0.13), SoftParts.STEEL, SoftParts.GLOSS, 1)
	b.box(Vector3(0.24, 0.035, 0.22), 0.014, body * _at(0, 0.44, 0), SoftParts.STEEL, SoftParts.GLOSS)
	for i: int in 9:
		var angle: float = PI * i / 8.0
		b.ball(Vector3(0.018, 0.022, 0.018), body * _at(cos(angle) * 0.065, 0.375, 0.05 - sin(angle) * 0.09), SoftParts.SCREEN_LIGHT, SoftParts.GLOSS, 8, 0.0)
		if i % 2 == 0:
			b.cylinder(0.004, 0.004, 0.05, 0.001, body * _at(cos(angle) * 0.065, 0.385, 0.05 - sin(angle) * 0.09), SoftParts.SCREEN_LIGHT, SoftParts.GLOSS, 6)
	b.box(Vector3(0.38, 0.36, 0.36), 0.07, body * _at(0, 0.375, 0), Color(1.0, 0.55, 0.12, 0.42), SoftParts.GLASS_KIND, 3, 0.0)
	b.box(Vector3(0.15, 0.08, 0.016), 0.007, body * _at(0, 0.1, 0.207), SoftParts.PETROL, SoftParts.GLOSS, 1)
	b.box(Vector3(0.1, 0.016, 0.006), 0.003, body * _at(0, 0.09, 0.216), ORANGE, SoftParts.GLOW, 1, 0.0)
	b.box(Vector3(0.06, 0.012, 0.006), 0.003, body * _at(-0.02, 0.115, 0.216), SoftParts.CREAM, SoftParts.GLOW, 1, 0.0)
	SoftParts.bottle(b, _at(-0.12, h, -0.21), ORANGE, SoftParts.PETROL, 0.19)
	SoftParts.bottle(b, _at(-0.24, h, -0.23), TEAL, SoftParts.PETROL, 0.16)
	SoftParts.bottle(b, _at(-0.48, h, -0.2), SoftParts.CREAM, ORANGE, 0.21)
	return b


static func curing() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var h: float = SoftParts.BENCH_HEIGHT
	SoftParts.bench(b, 1.2, LAVENDER)
	# Waschgerät: Glasbehälter mit Flüssigkeit und Deckel
	var washer: Transform3D = _at(0.43, h, -0.14)
	b.contact(Vector2(0.24, 0.24), 0.05, washer.origin + Vector3(0, 0.003, 0), 0.4)
	b.cylinder(0.135, 0.125, 0.07, 0.02, washer, SoftParts.CREAM, SoftParts.GLOSS)
	b.cylinder(0.105, 0.105, 0.13, 0.008, washer * _at(0, 0.07, 0), SoftParts.WATER, SoftParts.GLASS_KIND)
	b.cylinder(0.118, 0.118, 0.22, 0.01, washer * _at(0, 0.068, 0), SoftParts.GLASS, SoftParts.GLASS_KIND)
	b.cylinder(0.128, 0.115, 0.04, 0.014, washer * _at(0, 0.285, 0), LAVENDER.darkened(0.2), SoftParts.GLOSS)
	b.ball(Vector3(0.03, 0.025, 0.03), washer * _at(0, 0.335, 0), SoftParts.BRASS, SoftParts.GLOSS, 10)
	for bubble: Vector3 in [Vector3(0.05, 0.15, 0.08), Vector3(-0.04, 0.17, 0.085), Vector3(0.0, 0.12, 0.1)]:
		b.ball(Vector3.ONE * 0.012, washer * _at(bubble.x, bubble.y, bubble.z), SoftParts.WHITE, SoftParts.GLOSS, 6, 0.0)
	# Lichtgerät mit violettem Fenster
	var oven: Transform3D = _at(0.06, h, -0.13)
	b.contact(Vector2(0.32, 0.3), 0.06, oven.origin + Vector3(0, 0.003, 0), 0.4)
	b.box(Vector3(0.36, 0.36, 0.34), 0.09, oven * _at(0, 0.18, 0), SoftParts.CREAM, SoftParts.GLOSS, 4)
	b.box(Vector3(0.25, 0.19, 0.03), 0.013, oven * _at(0, 0.2, 0.162), LAVENDER.darkened(0.35), SoftParts.GLOSS)
	b.box(Vector3(0.2, 0.14, 0.012), 0.005, oven * _at(0, 0.2, 0.177), VIOLET_LIGHT, SoftParts.GLOW, 1, 0.0)
	b.ball(Vector3(0.05, 0.035, 0.008), oven * _at(0, 0.19, 0.184), Color(0.9, 0.8, 1.0), SoftParts.GLOW, 10, 0.0)
	for i: int in 2:
		b.cylinder(0.02, 0.017, 0.018, 0.005, oven * _at(-0.05 + i * 0.1, 0.065, 0.158, Vector3(90, 0, 0)), SoftParts.BRASS, SoftParts.GLOSS, 10, 0.0)
	return b


# --- Einzelteile ------------------------------------------------------------

static func _at(x: float, y: float, z: float, rotation: Vector3 = Vector3.ZERO) -> Transform3D:
	return SoftParts.at(x, y, z, rotation)


static func _computer(b: SoftMeshBuilder, base: Transform3D) -> void:
	b.contact(Vector2(0.18, 0.36), 0.06, base.origin + Vector3(0, 0.006, 0), 0.4)
	b.box(Vector3(0.2, 0.42, 0.4), 0.035, base * _at(0, 0.22, 0), SoftParts.PETROL, SoftParts.GLOSS)
	b.ball(Vector3(0.012, 0.012, 0.006), base * _at(0, 0.36, 0.2), SoftParts.LED, SoftParts.GLOW, 8, 0.0)


static func _parcel(b: SoftMeshBuilder, base: Transform3D, size: Vector3) -> void:
	b.contact(Vector2(size.x - 0.03, size.z - 0.03), 0.05, base.origin + Vector3(0, 0.003, 0), 0.35)
	b.box(size, 0.018, base * _at(0, size.y * 0.5, 0), SoftParts.CARDBOARD)
	b.box(Vector3(0.05, size.y + 0.004, size.z + 0.004), 0.018, base * _at(0, size.y * 0.5, 0), SoftParts.CARDBOARD.lerp(SoftParts.WHITE, 0.45),
		SoftParts.GLOSS, 2, 0.0)
	b.box(Vector3(0.09, 0.06, 0.006), 0.003, base * _at(size.x * 0.27, size.y * 0.55, size.z * 0.5), SoftParts.WHITE, SoftParts.MATTE, 1, 0.0)


## Praller Gipssack mit Zipfel und farbigem Etikett.
static func _sack(b: SoftMeshBuilder, base: Transform3D, accent: Color) -> void:
	var flat: Transform3D = base * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.78)), Vector3.ZERO)
	b.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0.0), Vector2(0.105, 0.02), Vector2(0.118, 0.07), Vector2(0.112, 0.14),
		Vector2(0.09, 0.19), Vector2(0.05, 0.215), Vector2(0.042, 0.225)]), flat, SACK, SoftParts.MATTE, 18, 0.3)
	# Oben offen und umgekrempelt, man sieht das Pulver
	b.lathe(PackedVector2Array([Vector2(0.042, 0.222), Vector2(0.07, 0.24), Vector2(0.088, 0.262), Vector2(0.08, 0.272),
		Vector2(0.066, 0.262)]), flat, SACK.lightened(0.18), SoftParts.MATTE, 18, 0.0)
	b.ball(Vector3(0.068, 0.028, 0.055), base * _at(0, 0.258, 0), SoftParts.WHITE, SoftParts.MATTE, 12)
	b.ball(Vector3(0.056, 0.056, 0.02), base * _at(0, 0.095, 0.083), accent, SoftParts.GLOSS, 16, 0.0)
	SoftParts.tooth(b, base * _at(0, 0.095, 0.104), 0.056, SoftParts.WHITE)


## Rüttler „Rudi“: das Bedienfeld wirkt mit zwei Reglern und Schlitz wie ein Gesicht.
static func _vibrator(b: SoftMeshBuilder, base: Transform3D) -> void:
	b.contact(Vector2(0.3, 0.24), 0.05, base.origin + Vector3(0, 0.003, 0), 0.4)
	for x: float in [-0.11, 0.11]:
		for z: float in [-0.08, 0.08]:
			b.cylinder(0.024, 0.02, 0.025, 0.006, base * _at(x, 0, z), SoftParts.PETROL, SoftParts.MATTE, 8)
			b.cylinder(0.016, 0.016, 0.035, 0.004, base * _at(x * 0.82, 0.145, z * 0.75), SoftParts.STEEL, SoftParts.GLOSS, 8)
	b.box(Vector3(0.32, 0.13, 0.25), 0.045, base * _at(0, 0.085, 0), SoftParts.GUM, SoftParts.GLOSS, 3)
	SoftParts.eyes(b, base * _at(0, 0.1, 0.125), 0.14, 0.034)
	SoftParts.smile(b, base * _at(0, 0.052, 0.124), 0.08)
	b.box(Vector3(0.28, 0.032, 0.21), 0.015, base * _at(0, 0.19, 0), SoftParts.PETROL.lightened(0.12))


## Abformung auf dem Rüttler (beim Ausgießen in 3D ersetzt).
static func _vibrator_tray(b: SoftMeshBuilder, base: Transform3D) -> void:
	# Abdrucklöffel mit rosa Abformung
	b.box(Vector3(0.15, 0.03, 0.12), 0.014, base * _at(-0.01, 0.222, 0), SoftParts.STEEL, SoftParts.GLOSS)
	b.box(Vector3(0.13, 0.034, 0.1), 0.016, base * _at(-0.01, 0.243, 0), Color(0.98, 0.66, 0.72))
	b.box(Vector3(0.1, 0.014, 0.034), 0.007, base * _at(0.1, 0.226, 0), SoftParts.STEEL, SoftParts.GLOSS, 1)
	for i: int in 7:
		var angle: float = PI * (0.5 + i / 6.0)
		b.ball(Vector3(0.012, 0.006, 0.01), base * _at(0.018 + cos(angle) * 0.055, 0.26, sin(angle) * 0.034), SoftParts.PLASTER,
			SoftParts.MATTE, 6, 0.0)


## Vakuum-Anmischgerät: Säule mit Kopf, Becher darunter, Manometer vorn.
static func _mixer(b: SoftMeshBuilder, base: Transform3D) -> void:
	b.contact(Vector2(0.2, 0.24), 0.05, base.origin + Vector3(0, 0.003, 0), 0.4)
	b.box(Vector3(0.21, 0.055, 0.25), 0.026, base * _at(0, 0.03, 0), SoftParts.MINT_DARK, SoftParts.GLOSS)
	b.box(Vector3(0.13, 0.4, 0.1), 0.045, base * _at(0, 0.23, -0.07), SoftParts.CREAM, SoftParts.GLOSS)
	b.box(Vector3(0.2, 0.15, 0.24), 0.06, base * _at(0, 0.42, 0), SoftParts.MINT, SoftParts.GLOSS, 3)
	b.cylinder(0.022, 0.022, 0.06, 0.005, base * _at(0, 0.29, 0.04), SoftParts.STEEL, SoftParts.GLOSS, 10)
	var dial: Transform3D = base * _at(0, 0.425, 0.115, Vector3(90, 0, 0))
	b.cylinder(0.056, 0.052, 0.02, 0.007, dial, SoftParts.BRASS, SoftParts.GLOSS, 18, 0.0)
	b.cylinder(0.043, 0.043, 0.006, 0.002, dial * _at(0, 0.017, 0), SoftParts.WHITE, SoftParts.MATTE, 18, 0.0)


## Becher und Zeiger des Anmischgeräts (beim Anmischen in 3D ersetzt).
static func _mixer_cup(b: SoftMeshBuilder, base: Transform3D) -> void:
	b.cylinder(0.062, 0.076, 0.15, 0.014, base * _at(0, 0.058, 0.04), SoftParts.WHITE, SoftParts.GLOSS, 18)
	b.cylinder(0.082, 0.078, 0.028, 0.01, base * _at(0, 0.2, 0.04), SoftParts.GUM, SoftParts.GLOSS, 18)
	var dial: Transform3D = base * _at(0, 0.425, 0.115, Vector3(90, 0, 0))
	b.box(Vector3(0.006, 0.004, 0.036), 0.002, dial * _at(0.008, 0.024, -0.009, Vector3(0, -38, 0)), SoftParts.GUM, SoftParts.MATTE, 1, 0.0)
	b.ball(Vector3(0.008, 0.006, 0.008), dial * _at(0, 0.024, 0), SoftParts.PETROL, SoftParts.MATTE, 6, 0.0)


## Digitale Waage mit grünem Gummibecher, darin Pulver und Spatel.
static func _scale(b: SoftMeshBuilder, base: Transform3D) -> void:
	b.contact(Vector2(0.18, 0.18), 0.04, base.origin + Vector3(0, 0.003, 0), 0.4)
	b.box(Vector3(0.2, 0.045, 0.2), 0.02, base * _at(0, 0.024, 0), SoftParts.CREAM, SoftParts.GLOSS)
	b.box(Vector3(0.1, 0.026, 0.012), 0.005, base * _at(0, 0.024, 0.098), SoftParts.PETROL, SoftParts.GLOSS, 1)
	for i: int in 3:
		b.box(Vector3(0.016, 0.014, 0.004), 0.002, base * _at(-0.026 + i * 0.026, 0.024, 0.105), SoftParts.LED, SoftParts.GLOW, 1, 0.0)
	b.cylinder(0.078, 0.078, 0.012, 0.004, base * _at(0, 0.046, -0.012), SoftParts.STEEL, SoftParts.GLOSS, 18)
	b.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0.0), Vector2(0.048, 0.01), Vector2(0.07, 0.045), Vector2(0.082, 0.085),
		Vector2(0.086, 0.092), Vector2(0.079, 0.094), Vector2(0.074, 0.085), Vector2(0.066, 0.06)]),
		base * _at(0, 0.058, -0.012), Color(0.45, 0.8, 0.5), SoftParts.GLOSS, 18)
	b.ball(Vector3(0.069, 0.026, 0.069), base * _at(0, 0.125, -0.012), SoftParts.WHITE, SoftParts.MATTE, 12)
	b.box(Vector3(0.02, 0.17, 0.01), 0.005, base * _at(0.042, 0.19, -0.03, Vector3(-12, 0, -24)), SoftParts.HONEY, SoftParts.WOOD, 1)


static func _measuring_cylinder(b: SoftMeshBuilder, base: Transform3D) -> void:
	b.contact(Vector2(0.08, 0.08), 0.03, base.origin + Vector3(0, 0.003, 0), 0.35)
	b.cylinder(0.046, 0.042, 0.016, 0.006, base, SoftParts.WHITE, SoftParts.GLOSS, 6)
	b.cylinder(0.025, 0.025, 0.13, 0.004, base * _at(0, 0.017, 0), SoftParts.WATER, SoftParts.GLASS_KIND, 12)
	b.cylinder(0.031, 0.031, 0.24, 0.006, base * _at(0, 0.014, 0), SoftParts.GLASS, SoftParts.GLASS_KIND, 12)
	for i: int in 5:
		b.box(Vector3(0.018 if i % 2 == 0 else 0.011, 0.003, 0.002), 0.001, base * _at(0, 0.06 + i * 0.035, 0.032), SoftParts.PETROL,
			SoftParts.MATTE, 1, 0.0)

class_name RoomModels
extends RefCounted
## Raumausstattung: Fenster, Tür, Regal, Pflanzen, Lampen, Schilder.

const SKY_BLUE: Color = Color(0.5, 0.8, 0.98)
const SKY_LIGHT: Color = Color(0.74, 0.92, 1.0)
const HILL_BACK: Color = Color(0.55, 0.82, 0.56)
const HILL_FRONT: Color = Color(0.42, 0.72, 0.42)
const TERRACOTTA: Color = Color(0.93, 0.5, 0.38)
const WOOD_DARK: Color = Color(0.72, 0.46, 0.27)
const BOARD_GREEN: Color = Color(0.17, 0.36, 0.33)

## Maße des Stationsschilds (die Schrift setzt `ProgressDisplay3D`).
const SIGN_SIZE: Vector3 = Vector3(1.08, 0.32, 0.05)


static func window() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	# Aussicht: Himmel, Wolken, Hügel (leuchtet, damit es draußen hell wirkt)
	b.box(Vector3(1.42, 1.02, 0.01), 0.002, _at(0, 0, 0), SKY_BLUE, SoftParts.GLOW, 1, 0.0)
	b.box(Vector3(1.42, 0.36, 0.01), 0.002, _at(0, -0.05, 0.002), SKY_LIGHT, SoftParts.GLOW, 1, 0.0)
	for puff: Vector3 in [Vector3(-0.42, 0.24, 0.1), Vector3(-0.3, 0.27, 0.13), Vector3(-0.17, 0.24, 0.1), Vector3(0.33, 0.14, 0.07),
			Vector3(0.43, 0.16, 0.09), Vector3(0.53, 0.14, 0.06)]:
		b.ball(Vector3(puff.z, puff.z * 0.6, 0.004), _at(puff.x, puff.y, 0.008), SoftParts.WHITE, SoftParts.GLOW, 14, 0.0)
	b.box(Vector3(1.42, 0.24, 0.01), 0.002, _at(0, -0.39, 0.01), HILL_FRONT, SoftParts.GLOW, 1, 0.0)
	for hill: Vector3 in [Vector3(-0.38, 0.3, 0.2), Vector3(0.42, 0.27, 0.26)]:
		b.ball(Vector3(hill.y, hill.z, 0.004), _at(hill.x, -0.28, 0.009), HILL_BACK, SoftParts.GLOW, 18, 0.0)
	for tree: Vector2 in [Vector2(-0.56, 0.09), Vector2(-0.08, 0.07), Vector2(0.17, 0.1), Vector2(0.6, 0.08)]:
		b.ball(Vector3(tree.y, tree.y * 1.15, 0.004), _at(tree.x, -0.25, 0.017), HILL_FRONT.darkened(0.12), SoftParts.GLOW, 12, 0.0)
	# Rahmen, Sprossen, Fensterbank mit Kaktus
	for x: float in [-0.73, 0.73]:
		b.box(Vector3(0.09, 1.16, 0.09), 0.03, _at(x, 0, 0.03), SoftParts.WHITE, SoftParts.GLOSS)
	for y: float in [-0.53, 0.53]:
		b.box(Vector3(1.55, 0.09, 0.09), 0.03, _at(0, y, 0.03), SoftParts.WHITE, SoftParts.GLOSS)
	b.box(Vector3(0.05, 1.0, 0.05), 0.018, _at(0, 0, 0.03), SoftParts.WHITE, SoftParts.GLOSS, 1)
	b.box(Vector3(1.4, 0.04, 0.04), 0.015, _at(0, 0.16, 0.03), SoftParts.WHITE, SoftParts.GLOSS, 1)
	b.box(Vector3(1.66, 0.055, 0.2), 0.024, _at(0, -0.585, 0.08), SoftParts.HONEY, SoftParts.WOOD)
	b.cylinder(0.04, 0.055, 0.075, 0.01, _at(0.52, -0.557, 0.1), TERRACOTTA, SoftParts.MATTE, 14)
	b.ball(Vector3(0.042, 0.062, 0.042), _at(0.52, -0.43, 0.1), SoftParts.LEAF, SoftParts.MATTE, 12)
	b.ball(Vector3(0.018, 0.014, 0.018), _at(0.52, -0.365, 0.1), SoftParts.GUM, SoftParts.MATTE, 8, 0.0)
	return b


static func door() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	for x: float in [-0.59, 0.59]:
		b.box(Vector3(0.12, 2.2, 0.1), 0.03, _at(x, 1.1, 0), SoftParts.WHITE, SoftParts.GLOSS)
	b.box(Vector3(1.3, 0.13, 0.1), 0.03, _at(0, 2.19, 0), SoftParts.WHITE, SoftParts.GLOSS)
	b.box(Vector3(1.08, 2.12, 0.07), 0.024, _at(0, 1.07, 0), TERRACOTTA, SoftParts.GLOSS)
	# Fenster in Zahnform-Rahmen, untere Kassette
	b.box(Vector3(0.7, 0.72, 0.04), 0.018, _at(0, 1.55, 0.025), SoftParts.WHITE, SoftParts.GLOSS)
	b.box(Vector3(0.58, 0.6, 0.02), 0.008, _at(0, 1.55, 0.042), SKY_LIGHT, SoftParts.GLOW, 1, 0.0)
	SoftParts.tooth(b, _at(0, 1.55, 0.055), 0.3, SoftParts.WHITE)
	b.box(Vector3(0.7, 0.62, 0.03), 0.012, _at(0, 0.58, 0.032), TERRACOTTA.lightened(0.14), SoftParts.MATTE, 1)
	b.cylinder(0.035, 0.03, 0.03, 0.01, _at(0.43, 1.02, 0.03, Vector3(90, 0, 0)), SoftParts.BRASS, SoftParts.GLOSS, 14, 0.0)
	b.box(Vector3(0.15, 0.03, 0.03), 0.013, _at(0.38, 1.02, 0.075), SoftParts.BRASS, SoftParts.GLOSS)
	b.box(Vector3(0.95, 0.015, 0.5), 0.006, _at(0, 0.008, 0.38), SoftParts.MINT_DARK, SoftParts.MATTE, 1)
	return b


static func coffee_corner() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	SoftParts.bench(b, 1.04, WOOD_DARK, 0.6)
	var h: float = SoftParts.BENCH_HEIGHT
	# Kaffeemaschine
	b.contact(Vector2(0.32, 0.3), 0.05, Vector3(-0.22, h + 0.003, -0.06), 0.4)
	b.box(Vector3(0.36, 0.06, 0.36), 0.025, _at(-0.22, h + 0.03, -0.03), SoftParts.PETROL, SoftParts.GLOSS)
	b.box(Vector3(0.36, 0.42, 0.17), 0.06, _at(-0.22, h + 0.23, -0.13), TERRACOTTA, SoftParts.GLOSS, 3)
	b.box(Vector3(0.38, 0.17, 0.33), 0.065, _at(-0.22, h + 0.39, -0.04), TERRACOTTA, SoftParts.GLOSS, 3)
	b.cylinder(0.03, 0.045, 0.05, 0.01, _at(-0.22, h + 0.26, 0.05), SoftParts.STEEL, SoftParts.GLOSS, 14)
	for i: int in 3:
		b.ball(Vector3(0.02, 0.02, 0.012), _at(-0.3 + i * 0.08, h + 0.4, 0.124), [SoftParts.CREAM, SoftParts.BRASS, SoftParts.LED][i],
			SoftParts.GLOW if i == 2 else SoftParts.GLOSS, 10, 0.0)
	SoftParts.mug(b, _at(-0.22, h + 0.06, 0.05), SoftParts.WHITE)
	for i: int in 3:
		SoftParts.mug(b, _at(0.1 + i * 0.14, h, -0.16, Vector3(0, -30, 0)), [SoftParts.GUM, StationModels.SKY, StationModels.YELLOW][i])
	# Keksdose
	b.cylinder(0.085, 0.095, 0.11, 0.02, _at(0.28, h, 0.09), SoftParts.MINT, SoftParts.GLOSS, 18)
	b.cylinder(0.1, 0.085, 0.03, 0.012, _at(0.28, h + 0.11, 0.09), SoftParts.CREAM, SoftParts.GLOSS, 18)
	b.ball(Vector3(0.022, 0.018, 0.022), _at(0.28, h + 0.15, 0.09), SoftParts.BRASS, SoftParts.GLOSS, 10)
	return b


static func plant() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(0.32, 0.32), 0.12, Vector3(0, 0.006, 0), 0.45)
	b.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.15, 0.02), Vector2(0.19, 0.28), Vector2(0.215, 0.29),
		Vector2(0.22, 0.31), Vector2(0.215, 0.36), Vector2(0.2, 0.37), Vector2(0.18, 0.35), Vector2(0.17, 0.32)]),
		Transform3D.IDENTITY, TERRACOTTA, SoftParts.MATTE, 22)
	b.cylinder(0.175, 0.175, 0.02, 0.005, _at(0, 0.315, 0), Color(0.4, 0.26, 0.18), SoftParts.MATTE, 16)
	# Große runde Blätter an dünnen Stielen
	for i: int in 13:
		var turn: float = i * 137.5
		var t: float = i / 12.0
		var lean: float = lerpf(62.0, 10.0, t)
		var length: float = lerpf(0.42, 0.72, t)
		var stem: Transform3D = _at(0, 0.32, 0, Vector3(0, turn, 0)) * _at(0, 0, 0, Vector3(lean, 0, 0))
		b.cylinder(0.009, 0.006, length, 0.002, stem, SoftParts.LEAF.darkened(0.2), SoftParts.MATTE, 6)
		b.ball(Vector3(0.105, 0.155, 0.018), stem * _at(0, length + 0.09, 0.0, Vector3(18, 0, 0)), SoftParts.LEAF.lerp(HILL_BACK, t * 0.6),
			SoftParts.MATTE, 12, 0.35)
	return b


static func shelf() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(1.18, 0.38), 0.12, Vector3(0, 0.006, 0), 0.45)
	for x: float in [-0.575, 0.575]:
		b.box(Vector3(0.05, 1.9, 0.4), 0.02, _at(x, 0.95, 0), SoftParts.CREAM, SoftParts.GLOSS)
	b.box(Vector3(1.12, 1.84, 0.02), 0.006, _at(0, 0.95, -0.185), SoftParts.MINT.lightened(0.2), SoftParts.MATTE, 1)
	for y: float in [0.08, 0.53, 0.98, 1.43, 1.88]:
		b.box(Vector3(1.18, 0.045, 0.4), 0.018, _at(0, y, 0), SoftParts.HONEY, SoftParts.WOOD)
	var colors: Array[Color] = [StationModels.SKY, StationModels.YELLOW, StationModels.EMBER, StationModels.TEAL, StationModels.LILAC]
	var index: int = 0
	for y: float in [0.553, 1.003, 1.453]:
		for x: float in [-0.41, -0.135, 0.14, 0.415]:
			index += 1
			# Lücken lassen das Regal benutzt aussehen
			if index in [4, 9]:
				continue
			var tilt: float = float((index * 7) % 9 - 4)
			var color: Color = colors[index % colors.size()]
			b.box(Vector3(0.24, 0.17, 0.3), 0.035, _at(x, y + 0.085, 0.01, Vector3(0, tilt, 0)), color, SoftParts.GLOSS)
			b.box(Vector3(0.12, 0.06, 0.008), 0.003, _at(x, y + 0.095, 0.01, Vector3(0, tilt, 0)) * _at(0, 0, 0.151), SoftParts.WHITE,
				SoftParts.MATTE, 1, 0.0)
	SoftParts.jaw_model(b, _at(0.42, 0.553, 0.05).scaled_local(Vector3.ONE * 1.6), SoftParts.STONE)
	SoftParts.jaw_model(b, _at(-0.41, 1.453, 0.05).scaled_local(Vector3.ONE * 1.6), SoftParts.PLASTER)
	for x: float in [-0.29, 0.22]:
		b.box(Vector3(0.42, 0.3, 0.33), 0.02, _at(x, 0.253, 0), SoftParts.CARDBOARD)
		b.box(Vector3(0.06, 0.304, 0.334), 0.02, _at(x, 0.253, 0), SoftParts.CARDBOARD.lerp(SoftParts.WHITE, 0.45), SoftParts.GLOSS, 1, 0.0)
	return b


static func clock() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.cylinder(0.22, 0.21, 0.05, 0.02, _at(0, 0, -0.02, Vector3(90, 0, 0)), SoftParts.MINT, SoftParts.GLOSS, 28, 0.0)
	b.cylinder(0.175, 0.175, 0.012, 0.004, _at(0, 0, 0.024, Vector3(90, 0, 0)), SoftParts.CREAM, SoftParts.MATTE, 28, 0.0)
	for i: int in 12:
		var mark: Transform3D = _at(0, 0, 0.037, Vector3(0, 0, -i * 30.0)) * _at(0, 0.145, 0)
		b.box(Vector3(0.014, 0.036 if i % 3 == 0 else 0.018, 0.006), 0.003, mark, SoftParts.PETROL, SoftParts.MATTE, 1, 0.0)
	b.box(Vector3(0.018, 0.1, 0.008), 0.004, _at(0, 0, 0.041, Vector3(0, 0, 60)) * _at(0, 0.04, 0), SoftParts.PETROL, SoftParts.MATTE, 1, 0.0)
	b.box(Vector3(0.014, 0.14, 0.008), 0.004, _at(0, 0, 0.045, Vector3(0, 0, -60)) * _at(0, 0.055, 0), SoftParts.GUM, SoftParts.MATTE, 1, 0.0)
	b.ball(Vector3(0.016, 0.016, 0.01), _at(0, 0, 0.048), SoftParts.PETROL, SoftParts.GLOSS, 10, 0.0)
	return b


static func bin() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.contact(Vector2(0.28, 0.28), 0.1, Vector3(0, 0.006, 0), 0.45)
	b.cylinder(0.14, 0.165, 0.44, 0.025, Transform3D.IDENTITY, SoftParts.MINT_DARK, SoftParts.GLOSS, 22)
	b.lathe(PackedVector2Array([Vector2(0.175, 0.44), Vector2(0.18, 0.455), Vector2(0.15, 0.5), Vector2(0.07, 0.525), Vector2(0, 0.53)]),
		Transform3D.IDENTITY, SoftParts.CREAM, SoftParts.GLOSS, 22)
	b.box(Vector3(0.09, 0.02, 0.07), 0.008, _at(0, 0.03, 0.165), SoftParts.STEEL, SoftParts.GLOSS, 1)
	return b


## Hängelampe: runder Schirm mit leuchtender Unterseite. Ursprung = Decke.
static func ceiling_lamp() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.cylinder(0.07, 0.08, 0.03, 0.01, _at(0, -0.03, 0), SoftParts.WHITE)
	b.cylinder(0.01, 0.01, 0.3, 0.002, _at(0, -0.32, 0), SoftParts.PETROL, SoftParts.MATTE, 8)
	b.lathe(PackedVector2Array([Vector2(0.31, -0.54), Vector2(0.325, -0.53), Vector2(0.315, -0.5), Vector2(0.24, -0.41),
		Vector2(0.12, -0.345), Vector2(0.05, -0.32), Vector2(0, -0.315)]), Transform3D.IDENTITY, SoftParts.MINT, SoftParts.GLOSS, 24)
	b.ball(Vector3(0.29, 0.045, 0.29), _at(0, -0.525, 0), Color(1.0, 0.95, 0.8), SoftParts.GLOW, 20, 0.0)
	return b


## Leeres Wandschild für Stationsnamen. Ursprung = Schildmitte.
static func station_sign() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.box(SIGN_SIZE, 0.024, Transform3D.IDENTITY, SoftParts.HONEY, SoftParts.WOOD, 3, 0.2)
	b.box(SIGN_SIZE - Vector3(0.06, 0.06, 0.02), 0.012, _at(0, 0, 0.016), SoftParts.CREAM, SoftParts.MATTE, 1, 0.0)
	for x: float in [-1.0, 1.0]:
		b.ball(Vector3(0.011, 0.011, 0.007), _at(x * (SIGN_SIZE.x * 0.5 - 0.055), 0, 0.032), SoftParts.BRASS, SoftParts.GLOSS, 8, 0.0)
	return b


## Auftragstafel mit Holzrahmen, Kreideablage und Magneten. Ursprung = Tafelmitte.
static func order_board() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.box(Vector3(2.2, 1.2, 0.04), 0.01, _at(0, 0, 0), BOARD_GREEN, SoftParts.MATTE, 1, 0.0)
	for x: float in [-1.12, 1.12]:
		b.box(Vector3(0.09, 1.32, 0.08), 0.03, _at(x, 0, 0.005), SoftParts.HONEY, SoftParts.WOOD)
	for y: float in [-0.62, 0.62]:
		b.box(Vector3(2.32, 0.09, 0.08), 0.03, _at(0, y, 0.005), SoftParts.HONEY, SoftParts.WOOD)
	b.box(Vector3(0.7, 0.03, 0.09), 0.012, _at(0.55, -0.59, 0.07), SoftParts.HONEY, SoftParts.WOOD, 1)
	for i: int in 3:
		b.cylinder(0.01, 0.01, 0.08, 0.004, _at(0.4 + i * 0.12, -0.565, 0.075, Vector3(0, 20.0 * i, 90)),
			[SoftParts.WHITE, SoftParts.GUM, StationModels.YELLOW][i], SoftParts.MATTE, 8)
	b.box(Vector3(0.15, 0.04, 0.05), 0.014, _at(0.76, -0.555, 0.075), StationModels.SKY, SoftParts.MATTE)
	return b


## Zugenagelter Durchgang zum späteren Anbau. Ursprung = Bodenmitte.
static func annex_blocker() -> SoftMeshBuilder:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.box(Vector3(1.6, 2.3, 0.04), 0.004, _at(0, 1.15, 0), WOOD_DARK.darkened(0.55), SoftParts.MATTE, 1, 0.0)
	for i: int in 7:
		var y: float = 0.18 + i * 0.325
		var shade: Color = SoftParts.HONEY.lerp(WOOD_DARK, 0.25 + 0.3 * float((i * 3) % 4) / 3.0)
		b.box(Vector3(1.64, 0.3, 0.06), 0.022, _at(0, y, 0.06, Vector3(0, 0, float((i * 5) % 7 - 3) * 0.6)), shade, SoftParts.WOOD, 2, 0.25)
		for x: float in [-0.74, 0.74]:
			b.ball(Vector3(0.014, 0.014, 0.008), _at(x, y, 0.092), SoftParts.STEEL, SoftParts.GLOSS, 8, 0.0)
	b.box(Vector3(1.34, 0.86, 0.04), 0.018, _at(0, 1.5, 0.12), SoftParts.CREAM, SoftParts.MATTE, 2, 0.1)
	for i: int in 9:
		b.box(Vector3(0.1, 0.07, 0.012), 0.004, _at(-0.56 + i * 0.14, 1.12, 0.138, Vector3(0, 0, 0)),
			StationModels.YELLOW if i % 2 == 0 else SoftParts.PETROL, SoftParts.MATTE, 1, 0.0)
	return b


static func _at(x: float, y: float, z: float, rotation: Vector3 = Vector3.ZERO) -> Transform3D:
	return SoftParts.at(x, y, z, rotation)

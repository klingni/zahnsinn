class_name BenchHand
extends Node3D
## Eine Hand der Arbeitsansicht samt Unterarm im Kasack-Ärmel. Sie umfasst
## einen Gegenstand entlang ihrer Y-Achse; der Arm zeigt immer zum unteren
## Bildrand, egal wie das Werkzeug gerade gehalten wird.

enum HandSide { LEFT, RIGHT }

const SKIN: Color = Color(0.98, 0.76, 0.6)
const SLEEVE: Color = Color(0.42, 0.76, 0.67)
const CUFF: Color = Color(1.0, 0.98, 0.93)
const FINGER_COUNT: int = 4
const FINGER_GAP: float = 0.0215
const FINGER_RADIUS: float = 0.0118
## Länge der Finger bzw. des Daumens entlang des umfassten Gegenstands.
const FINGER_LENGTH: float = 0.088
const THUMB_LENGTH: float = 0.062
const MAX_WRAP: float = PI
const ARC_POINTS: int = 7
## Reicht auch bei gestrecktem Arm bis unter den Bildrand.
const ARM_LENGTH: float = 0.95
const SLEEVE_START: float = 0.17
## Ellbogen relativ zur Kamera (x wird für die linke Hand gespiegelt).
const ELBOW: Vector3 = Vector3(0.36, -0.5, -0.32)

var _side: float = 1.0
var _wrist: Vector3
var _arm: MeshInstance3D


## `grip_radius`: Radius des Gegenstands, den die Hand umfasst.
static func create(side: HandSide, grip_radius: float) -> BenchHand:
	var hand: BenchHand = BenchHand.new()
	hand._build(1.0 if side == HandSide.RIGHT else -1.0, grip_radius)
	return hand


func _build(side: float, grip_radius: float) -> void:
	_side = side
	_wrist = Vector3(side * (grip_radius + 0.02), -0.004, 0.045)
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	b.box(Vector3(0.034, 0.094, 0.086), 0.016, Transform3D(Basis.IDENTITY, Vector3(side * (grip_radius + 0.018), 0.0, 0.006)), SKIN, SoftMeshBuilder.MATTE, 3)
	var ring: float = grip_radius + FINGER_RADIUS * 0.9
	for i: int in FINGER_COUNT:
		var y: float = (i - (FINGER_COUNT - 1) * 0.5) * FINGER_GAP
		# Zeige- bis kleiner Finger sind unterschiedlich lang
		var length: float = FINGER_LENGTH * [0.84, 0.95, 1.0, 0.92][i]
		b.tube(_arc(0.35, length / ring, ring, y, y), FINGER_RADIUS, Transform3D.IDENTITY, SKIN)
	b.tube(_arc(-0.45, -THUMB_LENGTH / ring, ring + 0.002, 0.026, 0.044), FINGER_RADIUS * 1.16, Transform3D.IDENTITY, SKIN)
	b.ball(Vector3(0.031, 0.034, 0.034), Transform3D(Basis.IDENTITY, _wrist), SKIN)
	var hand_mesh: MeshInstance3D = MeshInstance3D.new()
	hand_mesh.mesh = b.commit()
	add_child(hand_mesh)
	_arm = MeshInstance3D.new()
	_arm.mesh = _build_arm()
	_arm.top_level = true
	add_child(_arm)
	set_notify_transform(true)


## Bogen um den Gegenstand; Winkel 0 = Handfläche, positiv = von hinten herum.
func _arc(start: float, sweep: float, radius: float, from_y: float, to_y: float) -> PackedVector3Array:
	var path: PackedVector3Array = PackedVector3Array()
	var limited: float = clampf(sweep, -MAX_WRAP, MAX_WRAP)
	for i: int in ARC_POINTS:
		var t: float = float(i) / (ARC_POINTS - 1)
		var angle: float = start + limited * t
		path.append(Vector3(_side * cos(angle) * radius, lerpf(from_y, to_y, t), -sin(angle) * radius))
	return path


## Unterarm entlang −Z, vom Handgelenk weg.
static func _build_arm() -> ArrayMesh:
	var b: SoftMeshBuilder = SoftMeshBuilder.new()
	var away: Transform3D = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	b.cylinder(0.029, 0.04, SLEEVE_START + 0.05, 0.01, away, SKIN, SoftMeshBuilder.MATTE, 16, 0.0)
	b.cylinder(0.051, 0.053, 0.024, 0.01, away.translated(Vector3(0, 0, -SLEEVE_START)), CUFF, SoftMeshBuilder.MATTE, 18, 0.0)
	b.cylinder(0.048, 0.062, ARM_LENGTH - SLEEVE_START, 0.012, away.translated(Vector3(0, 0, -SLEEVE_START - 0.014)), SLEEVE, SoftMeshBuilder.MATTE, 18, 0.0)
	return b.commit()


func _process(_delta: float) -> void:
	_update_arm()


## Bewegt sich die Hand erst nach `_process` (Tween), folgt der Arm noch im selben Bild.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_update_arm()


func _update_arm() -> void:
	if not is_inside_tree() or _arm == null or not _arm.is_inside_tree():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var from: Vector3 = global_transform * _wrist
	var elbow: Vector3 = camera.global_transform * Vector3(ELBOW.x * _side, ELBOW.y, ELBOW.z)
	if from.distance_squared_to(elbow) > 0.0001:
		_arm.look_at_from_position(from, elbow, Vector3.UP if absf(from.direction_to(elbow).y) < 0.98 else Vector3.BACK)

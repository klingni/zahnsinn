class_name CrownNestingMinigame
extends Minigame
## Krone in der Ronde platzieren (CAM): Die Krone muss ganz in die Ronde passen
## und darf keine Stelle treffen, an der schon gefräst wurde. Etwas Abstand
## braucht es für die Haltestege. Mausklick setzt die Krone.

## Maße in Pixeln (Rondendurchmesser entspricht rund 98 mm).
const DISC_RADIUS: float = 130.0
const CROWN_RADIUS: float = 26.0
## Abstand für Haltestege und Fräserdurchmesser – ab hier volle Punkte.
const SAFE_MARGIN: float = 8.0
const USED_SPOT_COUNT_MIN: int = 4
const USED_SPOT_COUNT_MAX: int = 7
const USED_SPOT_RADIUS_MIN: float = 22.0
const USED_SPOT_RADIUS_MAX: float = 32.0
const PLACEMENT_ATTEMPTS: int = 200
const TIME_LIMIT: float = 20.0
const USED_COLOR: Color = Color(0.25, 0.27, 0.3)
const GOOD_COLOR: Color = Color(0.3, 0.85, 0.4, 0.8)
const BAD_COLOR: Color = Color(0.95, 0.3, 0.25, 0.8)
const OUTLINE_COLOR: Color = Color(0.6, 0.6, 0.65)

## Bereits gefräste Stellen: x, y = Mittelpunkt relativ zur Rondenmitte, z = Radius.
var used_spots: Array[Vector3] = []
var _crown_position: Vector2 = Vector2.ZERO
var _time_left: float = TIME_LIMIT
var _disc_color: Color = Color.WHITE
var _time_label: Label
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _start() -> void:
	_rng.randomize()
	_disc_color = context.get(CONTEXT_MATERIAL_COLOR, Color.WHITE) as Color
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_time_label = Label.new()
	add_child(_time_label)
	generate_used_spots()


func generate_used_spots() -> void:
	used_spots.clear()
	var count: int = _rng.randi_range(USED_SPOT_COUNT_MIN, USED_SPOT_COUNT_MAX)
	for attempt: int in PLACEMENT_ATTEMPTS:
		if used_spots.size() >= count:
			break
		var radius: float = _rng.randf_range(USED_SPOT_RADIUS_MIN, USED_SPOT_RADIUS_MAX)
		var max_distance: float = DISC_RADIUS - radius - SAFE_MARGIN
		var spot: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * max_distance
		var spot3: Vector3 = Vector3(spot.x, spot.y, radius)
		if get_clearance_between(spot, radius, used_spots) > SAFE_MARGIN:
			used_spots.append(spot3)
	queue_redraw()


## Kleinster Abstand einer Krone (Mitte relativ zur Rondenmitte) zu Rondenrand
## und gefrästen Stellen. Negativ = Überlappung.
func get_clearance(crown_center: Vector2) -> float:
	return get_clearance_between(crown_center, CROWN_RADIUS, used_spots)


func get_clearance_between(center: Vector2, radius: float, spots: Array[Vector3]) -> float:
	var clearance: float = DISC_RADIUS - center.length() - radius
	for spot: Vector3 in spots:
		clearance = minf(clearance, center.distance_to(Vector2(spot.x, spot.y)) - radius - spot.z)
	return clearance


## Krone an dieser Stelle setzen und bewerten (auch von Tests aufrufbar).
func place_at(crown_center: Vector2) -> void:
	_finish(MinigameRules.score_nesting(get_clearance(crown_center), SAFE_MARGIN))


func _process(delta: float) -> void:
	if _done:
		return
	_time_left -= delta
	_time_label.text = tr("MINIGAME_TIME_LEFT") % maxi(ceili(_time_left), 0)
	if _time_left <= 0.0:
		place_at(_crown_position)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_crown_position = (event as InputEventMouseMotion).position - _get_disc_center()
		queue_redraw()
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			place_at(button.position - _get_disc_center())


func _get_disc_center() -> Vector2:
	return size * 0.5


func _draw() -> void:
	var center: Vector2 = _get_disc_center()
	draw_circle(center, DISC_RADIUS, _disc_color)
	draw_arc(center, DISC_RADIUS, 0.0, TAU, 64, OUTLINE_COLOR, 2.0)
	for spot: Vector3 in used_spots:
		draw_circle(center + Vector2(spot.x, spot.y), spot.z, USED_COLOR)
	var fits: bool = get_clearance(_crown_position) >= SAFE_MARGIN
	draw_circle(center + _crown_position, CROWN_RADIUS, GOOD_COLOR if fits else BAD_COLOR)

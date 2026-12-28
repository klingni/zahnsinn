class_name TouchControls
extends Control
## Steuerung für Smartphones und Tablets: Joystick links zum Laufen, Wischen
## rechts zum Umsehen, Knöpfe für Benutzen, Ablegen, Info, Aufträge und Pause.
##
## Jeder Finger wird beim Aufsetzen einer Aufgabe zugeordnet, deshalb gehen
## Laufen, Umsehen und Knöpfe gleichzeitig. Die Knöpfe lösen dieselben
## Eingabe-Aktionen aus wie die Tastatur – der Rest des Spiels merkt keinen
## Unterschied.

enum Role { JOYSTICK, LOOK, BUTTON }

## Joystick-Radius in Bildpunkten (Viewport-Koordinaten).
const JOYSTICK_RADIUS: float = 80.0
## Anteil der Bildbreite/-höhe, in dem ein Finger den Joystick startet (links unten).
const JOYSTICK_ZONE_WIDTH: float = 0.4
const JOYSTICK_ZONE_TOP: float = 0.35
## Umsehen per Wischen ist etwas schneller als mit der Maus.
const LOOK_FACTOR: float = 1.6
const MARGIN: float = 24.0
const USE_RADIUS: float = 64.0
const SMALL_RADIUS: float = 38.0
const TOP_BUTTON_RADIUS: float = 30.0
const FILL: Color = Color(0.1, 0.22, 0.26, 0.6)
const FILL_PRESSED: Color = Color(0.98, 0.78, 0.36, 0.75)
const FILL_TARGET: Color = Color(0.31, 0.72, 0.62, 0.8)
const OUTLINE: Color = Color(1.0, 0.98, 0.93, 0.7)
const FONT_SIZE: int = 15
const PORTRAIT_FONT_SIZE: int = 26

## Der Spieler – nur für das Umsehen und um zu wissen, ob gerade gespielt wird.
@export var player: Player

var joystick: TouchJoystick = TouchJoystick.new(JOYSTICK_RADIUS)
var _roles: Dictionary[int, Role] = {}
## Letzte Position je Finger. `InputEventScreenDrag.relative` ist im Browser
## unbrauchbar, sobald mehrere Finger aufliegen: Godot verrechnet dort die
## Positionen verschiedener Finger miteinander, die Kamera würde springen.
var _last_positions: Dictionary[int, Vector2] = {}
## Finger → gedrückter Knopf (Aktionsname).
var _pressed_buttons: Dictionary[int, StringName] = {}
var _has_target: bool = false
## Arbeit in 3D: eigene Knöpfe, Wischen dosiert statt umzusehen.
var _bench_active: bool = false
var _bench_confirm_key: String = BenchMinigame.TOUCH_CONFIRM_KEY
## Lauf-Aktionen, die der Joystick gerade hält (nur diese gibt er wieder frei,
## damit die Tastatur unberührt bleibt).
var _held_moves: Array[StringName] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.interaction_prompt_changed.connect(
		func(_title: String, prompt: String, _has_info: bool) -> void:
			_has_target = not prompt.is_empty()
			queue_redraw()
	)
	EventBus.settings_changed.connect(_update_visibility)
	EventBus.bench_input_changed.connect(_on_bench_input_changed)
	EventBus.bench_confirm_changed.connect(
		func(label_key: String) -> void:
			_bench_confirm_key = label_key
			queue_redraw()
	)
	resized.connect(queue_redraw)
	_update_visibility()


## „[E] Krone konstruieren“ → „Krone konstruieren“ (auf dem Handy gibt es keine Tasten).
static func strip_key_hint(text: String) -> String:
	var hint: RegEx = RegEx.create_from_string("^\\[[^\\]]+\\]\\s*")
	return hint.sub(text, "")


## Tastenhinweise in Fließtexten durch die Namen der Touch-Knöpfe ersetzen,
## z. B. „mit [E] annehmen“ → „mit „Benutzen“ annehmen“.
static func replace_key_hints(text: String) -> String:
	var keys: Dictionary[String, String] = {
		"[E]": "TOUCH_USE", "[Q]": "TOUCH_DROP", "[I]": "TOUCH_INFO", "[Tab]": "TOUCH_ORDERS",
	}
	for key: String in keys:
		text = text.replace(key, TranslationServer.translate("TOUCH_KEY_QUOTE") % TranslationServer.translate(keys[key]))
	return text


func is_active() -> bool:
	return visible and _is_wanted()


func _is_wanted() -> bool:
	return player != null and (player.input_enabled or _bench_active)


func _on_bench_input_changed(is_enabled: bool) -> void:
	_release_all()
	_bench_active = is_enabled
	_update_visibility()
	queue_redraw()


func _process(_delta: float) -> void:
	_update_visibility()


func _update_visibility() -> void:
	var show: bool = Settings.is_touch_enabled() and _is_wanted()
	if show != visible:
		visible = show
		if not show:
			_release_all()
	_apply_movement()


func _input(event: InputEvent) -> void:
	if not is_active():
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			_on_touch_down(touch.index, touch.position)
		else:
			_on_touch_up(touch.index)
		get_viewport().set_input_as_handled()
		return
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag != null and _roles.has(drag.index):
		var relative: Vector2 = drag.position - _last_positions.get(drag.index, drag.position)
		_last_positions[drag.index] = drag.position
		match _roles[drag.index]:
			Role.JOYSTICK:
				joystick.drag(drag.position)
				queue_redraw()
			Role.LOOK:
				if _bench_active:
					EventBus.bench_dragged.emit(relative)
				else:
					player.look(relative, LOOK_FACTOR)
		get_viewport().set_input_as_handled()


func _on_touch_down(index: int, position: Vector2) -> void:
	_last_positions[index] = position
	var action: StringName = _button_at(position)
	if action != &"":
		_roles[index] = Role.BUTTON
		_pressed_buttons[index] = action
		_send_action(action, true)
	elif not _bench_active and _in_joystick_zone(position) and not joystick.active:
		_roles[index] = Role.JOYSTICK
		joystick.press(position)
	else:
		_roles[index] = Role.LOOK
	queue_redraw()


func _on_touch_up(index: int) -> void:
	_last_positions.erase(index)
	if not _roles.has(index):
		return
	match _roles[index]:
		Role.JOYSTICK:
			joystick.release()
		Role.BUTTON:
			_send_action(_pressed_buttons[index], false)
			_pressed_buttons.erase(index)
	_roles.erase(index)
	queue_redraw()


func _release_all() -> void:
	for index: int in _pressed_buttons:
		_send_action(_pressed_buttons[index], false)
	_pressed_buttons.clear()
	_roles.clear()
	_last_positions.clear()
	joystick.release()
	_apply_movement()
	queue_redraw()


## Joystick-Auslenkung auf die Lauf-Aktionen übertragen.
func _apply_movement() -> void:
	var direction: Vector2 = joystick.get_output()
	_set_axis(&"move_left", &"move_right", direction.x)
	_set_axis(&"move_forward", &"move_back", direction.y)


func _set_axis(negative: StringName, positive: StringName, value: float) -> void:
	for pair: Array in [[negative, -value], [positive, value]]:
		var action: StringName = pair[0]
		var strength: float = pair[1]
		if strength > 0.0:
			Input.action_press(action, strength)
			if not _held_moves.has(action):
				_held_moves.append(action)
		elif _held_moves.has(action):
			Input.action_release(action)
			_held_moves.erase(action)


func _send_action(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _in_joystick_zone(position: Vector2) -> bool:
	var area: Vector2 = size
	return position.x < area.x * JOYSTICK_ZONE_WIDTH and position.y > area.y * JOYSTICK_ZONE_TOP


# --- Knöpfe -----------------------------------------------------------------

## Aktion → [Mittelpunkt, Radius, Beschriftung].
func _get_buttons() -> Dictionary[StringName, Array]:
	var area: Vector2 = size
	var use_center: Vector2 = Vector2(area.x - MARGIN - USE_RADIUS, area.y - MARGIN - USE_RADIUS)
	var gap: float = USE_RADIUS + SMALL_RADIUS + 12.0
	if _bench_active:
		var bench: Dictionary[StringName, Array] = {
			&"interact": [use_center, USE_RADIUS, "TOUCH_USE"],
			&"drop": [Vector2(MARGIN + SMALL_RADIUS, area.y - MARGIN - SMALL_RADIUS), SMALL_RADIUS, "TOUCH_LEAVE"],
		}
		# Manche Handgriffe enden von selbst
		if not _bench_confirm_key.is_empty():
			bench[&"bench_confirm"] = [use_center + Vector2(10.0, -gap), SMALL_RADIUS, _bench_confirm_key]
		return bench
	return {
		&"interact": [use_center, USE_RADIUS, "TOUCH_USE"],
		&"drop": [use_center + Vector2(-gap, 18.0), SMALL_RADIUS, "TOUCH_DROP"],
		&"show_info": [use_center + Vector2(10.0, -gap), SMALL_RADIUS, "TOUCH_INFO"],
		&"open_orders": [Vector2(area.x * 0.5 - 40.0, MARGIN + TOP_BUTTON_RADIUS), TOP_BUTTON_RADIUS, "TOUCH_ORDERS"],
		&"pause": [Vector2(area.x * 0.5 + 40.0, MARGIN + TOP_BUTTON_RADIUS), TOP_BUTTON_RADIUS, "TOUCH_PAUSE"],
	}


func _button_at(position: Vector2) -> StringName:
	var buttons: Dictionary[StringName, Array] = _get_buttons()
	for action: StringName in buttons:
		var center: Vector2 = buttons[action][0]
		var radius: float = buttons[action][1]
		if position.distance_to(center) <= radius:
			return action
	return &""


# --- Zeichnen ---------------------------------------------------------------

func _draw() -> void:
	var font: Font = get_theme_default_font()
	var buttons: Dictionary[StringName, Array] = _get_buttons()
	for action: StringName in buttons:
		var center: Vector2 = buttons[action][0]
		var radius: float = buttons[action][1]
		var pressed: bool = _pressed_buttons.values().has(action)
		var fill: Color = FILL_PRESSED if pressed else FILL
		if action == &"interact" and (_has_target or _bench_active) and not pressed:
			fill = FILL_TARGET
		draw_circle(center, radius, fill)
		draw_arc(center, radius, 0.0, TAU, 32, OUTLINE, 2.0, true)
		var label: String = tr(buttons[action][2])
		var text_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		draw_string(font, center + Vector2(-text_size.x * 0.5, FONT_SIZE * 0.35), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.WHITE)
	if joystick.active:
		draw_circle(joystick.center, JOYSTICK_RADIUS, FILL)
		draw_arc(joystick.center, JOYSTICK_RADIUS, 0.0, TAU, 32, OUTLINE, 2.0, true)
		draw_circle(joystick.knob, JOYSTICK_RADIUS * 0.4, Color(1, 1, 1, 0.5))
	elif not _bench_active:
		# Hinweis, wo der Joystick liegt
		var hint_center: Vector2 = Vector2(MARGIN + JOYSTICK_RADIUS, size.y - MARGIN - JOYSTICK_RADIUS)
		draw_arc(hint_center, JOYSTICK_RADIUS, 0.0, TAU, 32, Color(1, 1, 1, 0.25), 2.0, true)
		draw_circle(hint_center, JOYSTICK_RADIUS * 0.4, Color(1, 1, 1, 0.2))
	if size.y > size.x:
		_draw_portrait_hint(font)


func _draw_portrait_hint(font: Font) -> void:
	var text: String = tr("TOUCH_ROTATE_HINT")
	var width: float = size.x - 2.0 * MARGIN
	var text_size: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, PORTRAIT_FONT_SIZE)
	var top: float = size.y * 0.4
	draw_rect(Rect2(0.0, top - 20.0, size.x, text_size.y + 40.0), Color(0, 0, 0, 0.7))
	draw_multiline_string(font, Vector2(MARGIN, top + PORTRAIT_FONT_SIZE), text, HORIZONTAL_ALIGNMENT_CENTER,
		width, PORTRAIT_FONT_SIZE, -1, Color.WHITE)

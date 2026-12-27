class_name BenchView
extends Node3D
## Arbeitsansicht an einer Station: Die Kamera beugt sich vom Spieler über den
## Arbeitsplatz und kehrt am Ende zurück. Bleibt über alle Abschnitte einer
## Minispiel-Kette bestehen, damit die Kamera zwischendurch nicht springt.
## Ursprung und Ausrichtung entsprechen der Station.

const MOVE_SECONDS: float = 0.55
const LEAVE_SECONDS: float = 0.35
const NEAR: float = 0.03
## In schmalen Fenstern wird der Blickwinkel weiter, damit seitlich nichts fehlt.
const MIN_ASPECT: float = 1.35

var _station: Station
var _camera: Camera3D
var _previous: Camera3D
var _from: Transform3D
var _from_fov: float
var _to: Transform3D
var _to_fov: float
var _progress: float = 1.0
var _is_leaving: bool = false


## Ansicht öffnen (`station` darf für Tests fehlen).
func open(station: Station) -> void:
	_station = station
	if _station != null:
		global_transform = _station.global_transform
		_station.set_bench_mode(true)
	_previous = get_viewport().get_camera_3d()
	_camera = Camera3D.new()
	_camera.near = NEAR
	add_child(_camera)
	if _previous != null:
		_camera.global_transform = _previous.global_transform
		_camera.fov = _previous.fov
	_camera.make_current()
	_to = _camera.global_transform
	_to_fov = _camera.fov
	EventBus.bench_work_changed.emit(true)


## Kamera auf einen Punkt richten (Koordinaten relativ zur Station).
func focus(eye: Vector3, target: Vector3, fov: float) -> void:
	_from = _camera.global_transform
	_from_fov = _camera.fov
	_to = global_transform * Transform3D(Basis.looking_at(target - eye), eye)
	_to_fov = fov
	_progress = 0.0


func is_leaving() -> bool:
	return _is_leaving


## Zurück zum Spieler; die Ansicht räumt sich danach selbst auf.
func leave() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	_from = _camera.global_transform
	_from_fov = _camera.fov
	_progress = 0.0
	if _station != null:
		_station.set_bench_mode(false)
	EventBus.bench_work_changed.emit(false)


## Rückweg überspringen und sofort aufräumen.
func finish_leaving() -> void:
	if is_instance_valid(_previous):
		_previous.make_current()
	queue_free()


func _process(delta: float) -> void:
	if _camera == null:
		return
	if _is_leaving:
		if not is_instance_valid(_previous):
			finish_leaving()
			return
		_to = _previous.global_transform
		_to_fov = _previous.fov
	_progress = minf(1.0, _progress + delta / (LEAVE_SECONDS if _is_leaving else MOVE_SECONDS))
	var weight: float = smoothstep(0.0, 1.0, _progress)
	var target_fov: float = _to_fov if _is_leaving else _widen(_to_fov)
	if _progress < 1.0:
		_camera.global_transform = _from.interpolate_with(_to, weight)
		_camera.fov = lerpf(_from_fov, target_fov, weight)
		return
	_camera.global_transform = _to
	_camera.fov = target_fov
	if _is_leaving:
		finish_leaving()


func _widen(fov: float) -> float:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = view.x / maxf(view.y, 1.0)
	if aspect >= MIN_ASPECT:
		return fov
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) * 0.5) * MIN_ASPECT / aspect))

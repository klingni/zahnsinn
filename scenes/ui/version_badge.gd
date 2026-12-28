class_name VersionBadge
extends PanelContainer
## Zeigt die Versionsnummer. Im Browser fragt sie zusätzlich beim Server nach,
## ob es schon eine neuere gibt – die installierte Web-App startet nämlich
## zuerst aus dem Zwischenspeicher. Ohne Netz bleibt es bei der Nummer.

const TIMEOUT_SECONDS: float = 10.0
const HTTP_OK: int = 200
const OUTDATED_COLOR: Color = Color(1.0, 0.82, 0.42)

var _request: HTTPRequest

@onready var _label: Label = %VersionLabel


func _ready() -> void:
	_label.text = tr("VERSION_LABEL") % VersionInfo.get_current()
	if not OS.has_feature("web") or not VersionInfo.is_release(VersionInfo.get_current()):
		return
	_request = HTTPRequest.new()
	_request.timeout = TIMEOUT_SECONDS
	_request.request_completed.connect(_on_request_completed)
	add_child(_request)
	visibility_changed.connect(_check_online)
	_check_online()


## Vergleicht mit der Nummer auf dem Server und passt die Anzeige an.
func show_online_version(online: String) -> void:
	var current: String = VersionInfo.get_current()
	if online.is_empty():
		return
	if VersionInfo.is_newer(online, current):
		_label.text = "%s\n%s" % [
			tr("VERSION_OUTDATED") % [current, online], tr("VERSION_UPDATE_HINT")
		]
		_label.add_theme_color_override("font_color", OUTDATED_COLOR)
	else:
		_label.text = tr("VERSION_CURRENT") % current
		_label.remove_theme_color_override("font_color")


func _check_online() -> void:
	if not is_visible_in_tree() or _request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var address: String = str(JavaScriptBridge.eval(
		"new URL('%s', window.location.href).href" % VersionInfo.ONLINE_FILE, true
	))
	# Die Zeit in der Adresse verhindert, dass der Browser eine alte Antwort liefert.
	_request.request("%s?t=%d" % [address, int(Time.get_unix_time_from_system())])


func _on_request_completed(
	result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray
) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and response_code == HTTP_OK:
		show_online_version(VersionInfo.parse_online(body.get_string_from_utf8()))

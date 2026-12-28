class_name VersionInfo
extends RefCounted
## Versionsnummer des Spiels, z. B. „0.6.53“: Haupt- und Etappennummer aus den
## Projekteinstellungen, dahinter die Baunummer. Die Baunummer trägt
## `tools/stamp_version.sh` beim Veröffentlichen ein; lokal steht dort „dev“.

const SETTING: String = "application/config/version"
## Liegt neben der Web-Version auf dem Server und nennt deren Nummer.
const ONLINE_FILE: String = "version.json"
const ONLINE_KEY: String = "version"


static func get_current() -> String:
	return str(ProjectSettings.get_setting(SETTING, ""))


## Liest die Nummer aus dem Inhalt von `version.json`, leer bei Unsinn.
static func parse_online(text: String) -> String:
	var json: JSON = JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return ""
	var version: String = str((json.data as Dictionary).get(ONLINE_KEY, ""))
	return version if is_release(version) else ""


## Veröffentlichte Fassungen bestehen nur aus Zahlen, „0.6.dev“ ist keine.
static func is_release(version: String) -> bool:
	if version.is_empty():
		return false
	for part: String in version.split("."):
		if not part.is_valid_int():
			return false
	return true


## Vergleicht Zahl für Zahl, damit 0.6.100 neuer ist als 0.6.99.
static func is_newer(candidate: String, current: String) -> bool:
	var left: PackedStringArray = candidate.split(".")
	var right: PackedStringArray = current.split(".")
	for i: int in maxi(left.size(), right.size()):
		var a: int = left[i].to_int() if i < left.size() else 0
		var b: int = right[i].to_int() if i < right.size() else 0
		if a != b:
			return a > b
	return false

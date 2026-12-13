extends GutTest
## Übersetzungen: Jede Sprache hat alle Schlüssel und dieselben Platzhalter.

const BASE_FILE: String = "res://localization/de.csv"
const OTHER_FILES: PackedStringArray = ["res://localization/en.csv"]


func test_all_languages_have_all_keys() -> void:
	var base: Dictionary = _read(BASE_FILE)
	for path: String in OTHER_FILES:
		var other: Dictionary = _read(path)
		for key: String in base:
			assert_true(other.has(key), "%s fehlt in %s" % [key, path])
		for key: String in other:
			assert_true(base.has(key), "%s gibt es nur in %s" % [key, path])


func test_placeholders_match() -> void:
	var base: Dictionary = _read(BASE_FILE)
	var pattern: RegEx = RegEx.create_from_string("%[+]?[.0-9]*[dsf%]")
	for path: String in OTHER_FILES:
		var other: Dictionary = _read(path)
		for key: String in base:
			if not other.has(key):
				continue
			assert_eq(
				_placeholders(pattern, str(other[key])), _placeholders(pattern, str(base[key])),
				"Platzhalter in %s (%s)" % [key, path]
			)


func _placeholders(pattern: RegEx, text: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for match: RegExMatch in pattern.search_all(text):
		found.append(match.get_string())
	return found


func _read(path: String) -> Dictionary:
	var result: Dictionary = {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	assert_not_null(file, "Datei fehlt: %s" % path)
	if file == null:
		return result
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 2 and not row[0].is_empty():
			result[row[0]] = row[1]
	return result

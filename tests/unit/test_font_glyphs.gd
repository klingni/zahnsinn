extends GutTest
## Im Browser gibt es keine Ersatzschrift des Systems: Alle Zeichen der
## Spieltexte müssen in der eingebauten Schrift vorhanden sein.

const FILES: Array[String] = ["res://localization/de.csv", "res://localization/en.csv"]


func test_all_text_characters_exist_in_font() -> void:
	var font: Font = ThemeDB.fallback_font
	var missing: Dictionary[String, bool] = {}
	for path: String in FILES:
		for character: String in FileAccess.get_file_as_string(path):
			if character.unicode_at(0) >= 32 and not font.has_char(character.unicode_at(0)):
				missing[character] = true
	assert_eq(missing.size(), 0, "Fehlende Zeichen: %s" % [missing.keys()])

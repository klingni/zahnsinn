extends GutTest
## Versionsnummer: Vergleich, Serverantwort und Anzeige.

const BADGE: PackedScene = preload("res://scenes/ui/version_badge.tscn")


func test_project_has_a_version() -> void:
	assert_ne(VersionInfo.get_current(), "")


func test_newer_is_compared_number_by_number() -> void:
	assert_true(VersionInfo.is_newer("0.6.100", "0.6.99"))
	assert_true(VersionInfo.is_newer("0.7.1", "0.6.200"))
	assert_false(VersionInfo.is_newer("0.6.53", "0.6.53"))
	assert_false(VersionInfo.is_newer("0.6.52", "0.6.53"), "Server hinkt nach: nicht veraltet")


func test_online_answer_is_read_and_nonsense_ignored() -> void:
	assert_eq(VersionInfo.parse_online('{"version":"0.6.53"}'), "0.6.53")
	assert_eq(VersionInfo.parse_online("<html>404</html>"), "")
	assert_eq(VersionInfo.parse_online("[]"), "")
	assert_eq(VersionInfo.parse_online('{"version":"abc"}'), "")
	assert_false(VersionInfo.is_release("0.6.dev"))


func test_badge_shows_state() -> void:
	var current: String = VersionInfo.get_current()
	var badge: VersionBadge = BADGE.instantiate() as VersionBadge
	add_child_autofree(badge)
	var label: Label = badge.get_node("%VersionLabel") as Label
	assert_string_contains(label.text, current)
	badge.show_online_version("999.0.1")
	assert_string_contains(label.text, current)
	assert_string_contains(label.text, "999.0.1")
	badge.show_online_version("0.0.1")
	assert_eq(label.text, tr("VERSION_CURRENT") % current)
	badge.show_online_version("")
	assert_eq(label.text, tr("VERSION_CURRENT") % current, "Keine Antwort ändert nichts")

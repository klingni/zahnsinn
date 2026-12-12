extends GutTest
## Einstellen, Entlassen, Gehälter und Speichern der Mitarbeiter (GameState).

const CONTENT: ContentData = preload("res://data/content.tres")


func before_each() -> void:
	GameState.reset()


func after_all() -> void:
	GameState.reset()


func test_hire_and_fire() -> void:
	var member: StaffMember = GameState.hire(CONTENT.find_employee_type(&"apprentice"))
	assert_not_null(member)
	assert_true(CONTENT.find_employee_type(&"apprentice").name_pool.has(member.display_name))
	assert_eq(GameState.staff.size(), 1)
	GameState.fire(member)
	assert_eq(GameState.staff.size(), 0)


func test_names_are_unique() -> void:
	var names: PackedStringArray = PackedStringArray()
	for i: int in CONTENT.max_staff:
		var member: StaffMember = GameState.hire(CONTENT.find_employee_type(&"master"))
		assert_false(names.has(member.display_name))
		names.append(member.display_name)


func test_max_staff() -> void:
	for i: int in CONTENT.max_staff:
		GameState.hire(CONTENT.find_employee_type(&"journeyman"))
	assert_false(GameState.can_hire())
	assert_null(GameState.hire(CONTENT.find_employee_type(&"journeyman")))


func test_salaries_are_paid_at_day_end() -> void:
	GameState.hire(CONTENT.find_employee_type(&"apprentice"))
	GameState.hire(CONTENT.find_employee_type(&"master"))
	var expected: int = 45 + 200
	assert_eq(GameState.get_daily_salaries(), expected)
	var money_before: int = GameState.money
	EventBus.day_ended.emit(GameState.day)
	assert_eq(GameState.day_stats.salaries, expected)
	assert_eq(GameState.money, money_before - expected - CONTENT.rent_per_day)
	assert_eq(GameState.day_stats.get_profit(), -(expected + CONTENT.rent_per_day))


func test_staff_survives_save_roundtrip() -> void:
	var member: StaffMember = GameState.hire(CONTENT.find_employee_type(&"journeyman"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	GameState.reset()
	GameState.from_dict(saved)
	assert_eq(GameState.staff.size(), 1)
	assert_eq(GameState.staff[0].display_name, member.display_name)
	assert_eq(GameState.staff[0].employee_type.id, &"journeyman")
	var next: StaffMember = GameState.hire(CONTENT.find_employee_type(&"apprentice"))
	assert_gt(next.id, member.id, "IDs werden nicht doppelt vergeben")

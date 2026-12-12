extends GutTest
## Beispieltest: prüft, dass GUT läuft und die Autoloads geladen sind.


func test_gut_runs() -> void:
	assert_true(true, "GUT sollte laufen.")


func test_autoloads_present() -> void:
	for autoload_name: String in ["EventBus", "TimeManager", "GameState", "OrderManager", "SaveManager"]:
		assert_true(
			get_tree().root.has_node(autoload_name),
			"Autoload %s sollte vorhanden sein." % autoload_name
		)

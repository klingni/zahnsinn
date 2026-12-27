extends GutTest
## Prüft Aufbau und Haltung der runden Figuren.


func _make(outfit: PersonFigure.Outfit) -> PersonFigure:
	var figure: PersonFigure = PersonFigure.new()
	add_child_autofree(figure)
	figure.build(outfit, Color.CORNFLOWER_BLUE, "Kim")
	return figure


func test_every_outfit_builds_visible_meshes() -> void:
	for outfit: PersonFigure.Outfit in [PersonFigure.Outfit.TECHNICIAN, PersonFigure.Outfit.DENTIST]:
		var meshes: Array[Node] = _make(outfit).find_children("*", "MeshInstance3D", true, false)
		assert_eq(meshes.size(), 6, "Körper, zwei Beine, zwei Arme und Kontaktschatten")
		for node: Node in meshes:
			assert_gt((node as MeshInstance3D).mesh.get_surface_count(), 0)


func test_arms_go_forward_when_carrying() -> void:
	var figure: PersonFigure = _make(PersonFigure.Outfit.TECHNICIAN)
	figure.is_carrying = true
	for step: int in 60:
		figure._process(0.05)
	for arm: Node3D in figure._arms:
		assert_almost_eq(arm.rotation.x, -PersonFigure.CARRY_ANGLE, 0.01)

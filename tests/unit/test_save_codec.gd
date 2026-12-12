extends GutTest
## Speicher-Kodierung: Hin- und Rückweg über JSON.

const CONTENT: ContentData = preload("res://data/content.tres")


func _through_json(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data)) as Dictionary


func test_order_roundtrip() -> void:
	var order: Order = Order.new()
	order.id = 7
	order.order_type = CONTENT.order_types[0]
	order.practice = CONTENT.practices[1]
	order.tooth = 36
	order.shade = "A3,5"
	order.arrival = 1000
	order.deadline = 2000
	order.status = Order.Status.IN_PROGRESS
	order.is_rush = true
	order.deadline_missed = true
	order.complaint_pending = true
	order.workpiece_state = Workpiece.State.SINTERED
	var copy: Order = SaveCodec.order_from_dict(_through_json(SaveCodec.order_to_dict(order)), CONTENT)
	assert_not_null(copy)
	assert_eq(copy.id, 7)
	assert_eq(copy.order_type, order.order_type)
	assert_eq(copy.practice, order.practice)
	assert_eq(copy.tooth, 36)
	assert_eq(copy.shade, "A3,5")
	assert_eq(copy.arrival, 1000)
	assert_eq(copy.deadline, 2000)
	assert_eq(copy.status, Order.Status.IN_PROGRESS)
	assert_true(copy.is_rush)
	assert_false(copy.is_remake)
	assert_true(copy.deadline_missed)
	assert_true(copy.complaint_pending)
	assert_eq(copy.workpiece_state, Workpiece.State.SINTERED)


func test_order_with_unknown_practice_is_skipped() -> void:
	var data: Dictionary = {"order_type": "zirconia_crown", "practice": "gibts_nicht"}
	assert_null(SaveCodec.order_from_dict(data, CONTENT))


func test_workpiece_roundtrip() -> void:
	var workpiece: Workpiece = Workpiece.new(4, CONTENT.order_types[0])
	workpiece.state = Workpiece.State.MILLED
	workpiece.quality = 60
	workpiece.material = CONTENT.materials[2]
	var copy: Workpiece = SaveCodec.workpiece_from_dict(
		_through_json(SaveCodec.workpiece_to_dict(workpiece)), CONTENT
	)
	assert_eq(copy.order_id, 4)
	assert_eq(copy.state, Workpiece.State.MILLED)
	assert_eq(copy.quality, 60)
	assert_eq(copy.material, workpiece.material)
	assert_true(copy.can_advance_to(Workpiece.State.FINISHED_GREEN))


func test_workpiece_without_material() -> void:
	var workpiece: Workpiece = Workpiece.new(1, CONTENT.order_types[0])
	var copy: Workpiece = SaveCodec.workpiece_from_dict(
		_through_json(SaveCodec.workpiece_to_dict(workpiece)), CONTENT
	)
	assert_null(copy.material)


func test_vector_roundtrip() -> void:
	var v: Vector3 = Vector3(1.5, -2.0, 3.25)
	assert_eq(SaveCodec.array_to_vector3(SaveCodec.vector3_to_array(v)), v)

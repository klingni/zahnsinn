class_name SaveCodec
extends RefCounted
## Wandelt Spielobjekte in JSON-taugliche Dictionaries um und zurück.
## Ressourcen werden über ihre `id` gespeichert und beim Laden in
## `ContentData` nachgeschlagen.

const SAVE_VERSION: int = 1


static func order_to_dict(order: Order) -> Dictionary:
	return {
		"id": order.id,
		"order_type": String(order.order_type.id),
		"practice": String(order.practice.id),
		"tooth": order.tooth,
		"shade": order.shade,
		"is_analog": order.is_analog,
		"shade_in_lab": order.shade_in_lab,
		"shade_taken": order.shade_taken,
		"arrival": order.arrival,
		"deadline": order.deadline,
		"status": order.status,
		"is_rush": order.is_rush,
		"is_remake": order.is_remake,
		"deadline_missed": order.deadline_missed,
		"complaint_pending": order.complaint_pending,
		"workpiece_state": order.workpiece_state,
	}


## Gibt null zurück, wenn Daten fehlen oder unbekannte IDs enthalten.
static func order_from_dict(data: Dictionary, content: ContentData) -> Order:
	var order_type: OrderTypeData = content.find_order_type(StringName(str(data.get("order_type", ""))))
	var practice: PracticeData = content.find_practice(StringName(str(data.get("practice", ""))))
	if order_type == null or practice == null:
		return null
	var order: Order = Order.new()
	order.id = int(data.get("id", 0))
	order.order_type = order_type
	order.practice = practice
	order.tooth = int(data.get("tooth", 0))
	order.shade = str(data.get("shade", ""))
	order.is_analog = bool(data.get("is_analog", false))
	order.shade_in_lab = bool(data.get("shade_in_lab", false))
	order.shade_taken = bool(data.get("shade_taken", false))
	order.arrival = int(data.get("arrival", 0))
	order.deadline = int(data.get("deadline", 0))
	order.status = int(data.get("status", Order.Status.WAITING)) as Order.Status
	order.is_rush = bool(data.get("is_rush", false))
	order.is_remake = bool(data.get("is_remake", false))
	order.deadline_missed = bool(data.get("deadline_missed", false))
	order.complaint_pending = bool(data.get("complaint_pending", false))
	order.workpiece_state = int(data.get("workpiece_state", Workpiece.State.NONE)) as Workpiece.State
	return order


static func workpiece_to_dict(workpiece: Workpiece) -> Dictionary:
	return {
		"order_id": workpiece.order_id,
		"order_type": String(workpiece.order_type.id),
		"is_analog": workpiece.is_analog,
		"state": workpiece.state,
		"quality": workpiece.quality,
		"material": String(workpiece.material.id) if workpiece.material != null else "",
	}


static func workpiece_from_dict(data: Dictionary, content: ContentData) -> Workpiece:
	var order_type: OrderTypeData = content.find_order_type(StringName(str(data.get("order_type", ""))))
	if order_type == null:
		return null
	var workpiece: Workpiece = Workpiece.new(int(data.get("order_id", 0)), order_type)
	workpiece.is_analog = bool(data.get("is_analog", false))
	workpiece.state = int(data.get("state", Workpiece.State.NONE)) as Workpiece.State
	workpiece.quality = int(data.get("quality", Workpiece.QUALITY_MAX))
	var material_id: String = str(data.get("material", ""))
	if not material_id.is_empty():
		workpiece.material = content.find_material(StringName(material_id))
	return workpiece


static func vector3_to_array(v: Vector3) -> Array[float]:
	return [v.x, v.y, v.z]


static func array_to_vector3(values: Array) -> Vector3:
	if values.size() < 3:
		return Vector3.ZERO
	return Vector3(float(values[0]), float(values[1]), float(values[2]))

class_name StaffMember
extends RefCounted
## Ein angestellter Mitarbeiter (nur Daten; die Figur im Labor ist `Worker`).

var id: int = 0
var employee_type: EmployeeTypeData
var display_name: String = ""


func _init(p_id: int = 0, p_type: EmployeeTypeData = null, p_name: String = "") -> void:
	id = p_id
	employee_type = p_type
	display_name = p_name


func to_dict() -> Dictionary:
	return {"id": id, "type": String(employee_type.id), "name": display_name}


## Gibt null zurück, wenn der Typ unbekannt ist.
static func from_dict(data: Dictionary, content: ContentData) -> StaffMember:
	var employee_type: EmployeeTypeData = content.find_employee_type(StringName(str(data.get("type", ""))))
	if employee_type == null:
		return null
	return StaffMember.new(int(data.get("id", 0)), employee_type, str(data.get("name", "")))

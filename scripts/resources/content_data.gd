class_name ContentData
extends Resource
## Sammelt alle Spielinhalte, damit Systeme sie an einer Stelle finden.

@export var order_types: Array[OrderTypeData] = []
@export var materials: Array[MaterialData] = []
@export var practices: Array[PracticeData] = []


## Alle Zahnfarben, für die es einen passenden Rohling gibt.
func get_available_shades() -> PackedStringArray:
	var shades: PackedStringArray = PackedStringArray()
	for material: MaterialData in materials:
		if not shades.has(material.shade):
			shades.append(material.shade)
	return shades

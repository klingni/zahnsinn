class_name TutorialData
extends Resource
## Geführter erster Arbeitstag: ein ruhiger Auftrag und die Schritte dazu.

## Übersetzungsschlüssel des Namens der Mentorfigur.
@export var mentor_name: String = ""
@export var steps: Array[TutorialStepData] = []

@export_group("Auftrag")
@export var order_type: OrderTypeData
@export var practice: PracticeData
## Zahn nach FDI.
@export_range(11, 48) var tooth: int = 36
@export var shade: String = "A2"
## Liefertermin: so viele Tage nach dem ersten Tag …
@export_range(0, 5) var deadline_day_offset: int = 1
## … um diese Uhrzeit (Minute des Tages).
@export_range(0, 1440, 15) var deadline_minute: int = 720

class_name Order
extends RefCounted
## Ein konkreter Auftrag einer Praxis.

enum Status {
	WAITING, ## Eingegangen, noch nicht angenommen
	IN_PROGRESS, ## Angenommen, Werkstück im Labor unterwegs
	SHIPPED, ## Versendet
}

var id: int = 0
var order_type: OrderTypeData
var practice: PracticeData
## Zahn nach FDI-Schema, z. B. 36 = erster Molar unten links.
var tooth: int = 0
## Gewünschte Zahnfarbe, z. B. „A2“.
var shade: String = ""
## Liefertermin als absolute Spielminute (siehe `GameClock.to_absolute_minute`).
var deadline: int = 0
var status: Status = Status.WAITING
## Aktueller Zustand des Werkstücks (für die Auftragstafel).
var workpiece_state: Workpiece.State = Workpiece.State.NONE


func is_open() -> bool:
	return status != Status.SHIPPED


func is_late_at(absolute_minute: int) -> bool:
	return absolute_minute > deadline

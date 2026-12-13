class_name Order
extends RefCounted
## Ein konkreter Auftrag einer Praxis.

enum Status {
	SCHEDULED, ## Geplant, aber noch nicht eingegangen (z. B. Eilauftrag am Vormittag)
	WAITING, ## Eingegangen, noch nicht angenommen
	IN_PROGRESS, ## Angenommen, Werkstück im Labor unterwegs
	SHIPPED, ## Versendet
}

var id: int = 0
var order_type: OrderTypeData
var practice: PracticeData
## Zahn nach FDI-Schema, z. B. 36 = erster Molar unten links;
## 1 = Oberkiefer, 2 = Unterkiefer (FDI 01/02, z. B. für Schienen).
var tooth: int = 0
## Gewünschte Zahnfarbe, z. B. „A2“ (leer bei Arbeiten ohne Zahnfarbe).
var shade: String = ""
## Der Patient kommt zur Farbnahme ins Labor (Farbe steht erst danach fest).
var shade_in_lab: bool = false
## Farbnahme erledigt (`shade` ist dann die im Labor bestimmte Farbe).
var shade_taken: bool = false
## Die Praxis schickt einen Abdruck statt eines Intraoralscans.
var is_analog: bool = false
## Eingang als absolute Spielminute (siehe `GameClock.to_absolute_minute`).
var arrival: int = 0
## Liefertermin als absolute Spielminute.
var deadline: int = 0
var status: Status = Status.WAITING
## Eilauftrag mit Aufpreis und Liefertermin am selben Tag.
var is_rush: bool = false
## Kostenlose Neuanfertigung nach einer Reklamation.
var is_remake: bool = false
## Liefertermin verstrichen (Anruf und Rufverlust wurden schon ausgelöst).
var deadline_missed: bool = false
## Versendet, aber die Praxis wird reklamieren (Anruf am nächsten Morgen).
var complaint_pending: bool = false
## Aktueller Zustand des Werkstücks (für die Auftragstafel).
var workpiece_state: Workpiece.State = Workpiece.State.NONE


## Muss die Farbe noch im Labor bestimmt werden?
func needs_shade_taking() -> bool:
	return shade_in_lab and not shade_taken


func is_open() -> bool:
	return status == Status.WAITING or status == Status.IN_PROGRESS


func is_late_at(absolute_minute: int) -> bool:
	return absolute_minute > deadline

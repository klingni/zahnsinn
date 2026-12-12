class_name StationData
extends Resource
## Beschreibt einen Arbeitsschritt bzw. eine Station.
##
## Die Bearbeitung besteht aus zwei Phasen:
## 1. Handarbeit (`manual_minutes`) – läuft nur, solange der Spieler an der Station steht.
## 2. Maschinenzeit (`machine_minutes`) – läuft selbstständig weiter.

@export var id: StringName = &""
## Übersetzungsschlüssel des Stationsnamens.
@export var display_name: String = ""
## Übersetzungsschlüssel für die Handlung beim Einlegen, z. B. „Krone in Sinterofen legen“.
@export var insert_action: String = ""
## Übersetzungsschlüssel des Infotexts „So ist das in echt“.
@export_multiline var info_text: String = ""
@export var input_state: Workpiece.State = Workpiece.State.NONE
@export var output_state: Workpiece.State = Workpiece.State.SCAN
@export_range(0.0, 600.0, 1.0, "suffix:min") var manual_minutes: float = 0.0
@export_range(0.0, 600.0, 1.0, "suffix:min") var machine_minutes: float = 0.0
## Anzahl gleichzeitig bearbeitbarer Werkstücke (z. B. Plätze im Sinterofen).
@export_range(1, 20) var capacity: int = 1
## Stromkosten pro Stunde, solange die Maschine läuft.
@export_range(0.0, 50.0, 0.1, "suffix:€/h") var power_cost_per_hour: float = 0.0


func get_total_minutes() -> float:
	return manual_minutes + machine_minutes

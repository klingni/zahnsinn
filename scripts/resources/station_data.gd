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
## Handwerklicher Schritt (CAD, Ausarbeiten, Malen): Hier hängt die
## Qualität davon ab, wer ihn ausführt.
@export var is_craft_step: bool = false
## Steht bei Stromausfall still (Gips bindet auch ohne Strom ab, gesägt wird von Hand).
@export var needs_power: bool = true
## Verbrauchsmaterial, das beim Einlegen berechnet wird (z. B. Gips, Druckharz).
## Rohlinge an der Fräsmaschine werden dort gewählt und gehören nicht hierher.
@export var consumed_materials: Array[MaterialData] = []

## Minispiel, das die Handarbeit des Spielers ersetzt (leer = keines).
@export var minigame: MinigameData

@export_group("Werkzeug")
## Preis eines neuen Werkzeugs, z. B. Fräser (0 = kein Verschleißwerkzeug).
@export_range(0, 500, 1, "suffix:€") var tool_cost: int = 0
## Verschleiß pro bearbeitetem Werkstück (1.0 = Werkzeug hinüber).
@export_range(0.0, 1.0, 0.01) var tool_wear_per_job: float = 0.0
## Qualitätsabzug bei völlig stumpfem Werkzeug.
@export_range(0, 50) var tool_wear_max_penalty: int = 0

@export_group("Geräusche")
## Schleife während der Handarbeit (z. B. Tastatur, Handstück).
@export var manual_sound: AudioStream
## Schleife, solange die Maschine läuft (z. B. Fräsen, Ofenbrummen).
@export var machine_sound: AudioStream
## Einmal, wenn ein Werkstück fertig ist (z. B. Piepen der Maschine).
@export var finish_sound: AudioStream

@export_group("Automatisierung")
## Werkstücke werden nacheinander statt gleichzeitig bearbeitet (Magazin).
@export var sequential: bool = false
## Die Maschine wählt den passenden Rohling selbst.
@export var auto_select_material: bool = false
## Neue Aufträge werden automatisch angenommen.
@export var auto_accept_orders: bool = false


func get_total_minutes() -> float:
	return manual_minutes + machine_minutes

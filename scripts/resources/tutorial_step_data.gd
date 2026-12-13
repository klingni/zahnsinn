class_name TutorialStepData
extends Resource
## Ein Schritt der Anleitung: Hinweistext, Ziel-Station (Pfeil) und wann er erledigt ist.

## Übersetzungsschlüssel des Hinweistexts.
@export_multiline var text: String = ""
## Station, über der der Pfeil schwebt (leer = kein Pfeil).
@export var target_station: StringName = &""
## Erledigt, sobald der Anleitungs-Auftrag diesen Zustand erreicht hat.
@export var goal_state: Workpiece.State = Workpiece.State.NONE
## Erledigt erst mit dem Feierabend (letzter Schritt).
@export var wait_for_day_end: bool = false

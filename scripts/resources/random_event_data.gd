class_name RandomEventData
extends Resource
## Ein Zufallsereignis im Laboralltag (Stromausfall, Fräserbruch …).
##
## Was genau passiert, bestimmt `kind`; Zeiten, Häufigkeit und Texte stehen
## hier, damit sie ohne Code angepasst werden können.

enum Kind {
	## Alle Geräte mit Strombedarf stehen still.
	POWER_OUTAGE,
	## Der Fräser einer laufenden Fräsmaschine bricht.
	TOOL_BREAK,
	## Rohlinge einer Zahnfarbe sind bis zu einer Uhrzeit nicht lieferbar.
	MATERIAL_DELAY,
	## Ein Zahnarzt steht persönlich in der Tür.
	DENTIST_VISIT,
}

@export var id: StringName = &""
@export var kind: Kind = Kind.POWER_OUTAGE
## Relative Häufigkeit gegenüber anderen Ereignissen.
@export_range(0, 100) var weight: int = 10
## Frühester Spieltag (am ersten Tag soll man in Ruhe ankommen).
@export_range(1, 100) var min_day: int = 2
## Zeitfenster für den Beginn (Minute des Tages).
@export_range(0, 1440, 5) var earliest_start: int = 8 * 60
@export_range(0, 1440, 5) var latest_start: int = 14 * 60
## Dauer in Spielminuten (0 = sofort vorbei).
@export_range(0, 600, 5, "suffix:min") var min_duration: int = 0
@export_range(0, 600, 5, "suffix:min") var max_duration: int = 0
## Feste Endzeit (Minute des Tages, z. B. 12:00); 0 = über die Dauer.
@export_range(0, 1440, 5) var end_minute: int = 0
## Übersetzungsschlüssel der Meldung zu Beginn (Platzhalter je nach Art).
@export var start_message: String = ""
## Übersetzungsschlüssel der Meldung am Ende (leer = keine).
@export var end_message: String = ""
## Ruf-Änderung (z. B. für ein Gespräch mit dem Zahnarzt bzw. wenn man ihn stehen lässt).
@export_range(-10, 10) var reputation_reward: int = 0
@export_range(-10, 10) var reputation_penalty: int = 0

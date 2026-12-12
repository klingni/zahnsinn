class_name PracticeData
extends Resource
## Eine (fiktive) Zahnarztpraxis, die Aufträge schickt.

@export var id: StringName = &""
## Übersetzungsschlüssel des Praxisnamens.
@export var display_name: String = ""
## Übersetzungsschlüssel für Humor-Sprüche beim Auftragseingang.
@export var quotes: PackedStringArray = PackedStringArray()

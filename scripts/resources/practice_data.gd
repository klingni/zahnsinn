class_name PracticeData
extends Resource
## Eine (fiktive) Zahnarztpraxis, die Aufträge schickt.

@export var id: StringName = &""
## Übersetzungsschlüssel des Praxisnamens.
@export var display_name: String = ""
## Übersetzungsschlüssel des Zahnarztnamens (für persönliche Besuche).
@export var dentist_name: String = ""
## Faktor auf den Grundpreis (z. B. 1.3 = Privatpraxis zahlt 30 % mehr).
@export_range(0.5, 3.0, 0.05) var price_factor: float = 1.0
## Anteil der Aufträge, die als Abdruck statt als Intraoralscan kommen (0–1).
@export_range(0.0, 1.0, 0.05) var analog_share: float = 0.0
## Ab diesem Ruf schickt die Praxis Aufträge.
@export_range(0, 100) var min_reputation: int = 0
## Übersetzungsschlüssel für Humor-Sprüche beim Auftragseingang.
@export var quotes: PackedStringArray = PackedStringArray()
## Sprüche, wenn statt eines Scans ein Abdruck kommt.
@export var analog_quotes: PackedStringArray = PackedStringArray()
## Sprüche bei einer Reklamation (Neuanfertigung).
@export var complaint_quotes: PackedStringArray = PackedStringArray()
## Sprüche, wenn der Liefertermin verpasst wurde.
@export var late_quotes: PackedStringArray = PackedStringArray()

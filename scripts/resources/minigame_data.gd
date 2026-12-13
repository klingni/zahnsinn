class_name MinigameData
extends Resource
## Ein Minispiel, das die Handarbeit an einer Station ersetzt (nur für den
## Spieler – Mitarbeiter erledigen den Schritt ohne Minispiel).
##
## Das Ergebnis (0.0–1.0) bestimmt den Qualitätsabzug am Werkstück.

@export var id: StringName = &""
## Übersetzungsschlüssel von Titel und Anleitung.
@export var title: String = ""
@export_multiline var instructions: String = ""
## Szene mit einem `Minigame`-Skript.
@export var scene: PackedScene
## Qualitätsabzug bei Ergebnis 0 (bei 1.0 gibt es keinen Abzug).
@export_range(0, 100) var max_quality_penalty: int = 20
## Ergebnis, wenn Minispiele im Pausenmenü abgeschaltet sind.
@export_range(0.0, 1.0, 0.05) var default_score: float = 0.7

class_name MinigameStageData
extends Resource
## Ein Abschnitt einer Minispiel-Kette: welches Minispiel und mit welchen
## Angaben, z. B. Gipsart und Pulvermenge beim Abwiegen.

@export var minigame: MinigameData
## Wird für diesen Abschnitt in den Kontext übernommen (Schlüssel siehe `Minigame`).
@export var parameters: Dictionary[String, Variant] = {}

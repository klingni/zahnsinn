class_name GameLocale
extends RefCounted
## Spielsprache. Englisch folgt in Etappe 5.

const DEFAULT: String = "de"


static func apply() -> void:
	TranslationServer.set_locale(DEFAULT)

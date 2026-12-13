class_name GameLocale
extends RefCounted
## Spielsprache: Deutsch oder Englisch, je nach Einstellung bzw. Systemsprache.


static func apply() -> void:
	TranslationServer.set_locale(Settings.get_effective_language())

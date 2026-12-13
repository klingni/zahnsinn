class_name TextFormat
extends RefCounted
## Zahlen und Zahnfarben in der Schreibweise der Spielsprache.
## Bewusst ohne Abhängigkeiten zu Autoloads, damit es überall nutzbar ist.


## Zahnfarbe: „A3,5“ (Deutsch) bzw. „A3.5“ (Englisch).
static func shade(code: String) -> String:
	return code.replace(",", TranslationServer.translate("FORMAT_DECIMAL_SEPARATOR"))


## Kommazahl mit einer Nachkommastelle.
static func decimal(value: float) -> String:
	return ("%.1f" % value).replace(".", TranslationServer.translate("FORMAT_DECIMAL_SEPARATOR"))

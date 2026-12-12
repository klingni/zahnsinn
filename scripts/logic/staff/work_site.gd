class_name WorkSite
extends RefCounted
## Sicht der Mitarbeiter-Planung auf eine Station – ohne Szene testbar.
## Jede `Station` hält ein `WorkSite`; Tests können eigene anlegen.

enum Kind {
	## Gewöhnliche Station: Werkstück rein, bearbeiten, raus.
	PROCESS,
	## Auftragseingang: Hier werden neue Aufträge angenommen.
	INTAKE,
	## Fräsmaschine: Zum Einlegen braucht es einen passenden Rohling.
	MILLING,
}

var processor: StationProcessor
var kind: Kind = Kind.PROCESS
var available: bool = true
## Standpunkt des Bedieners (für Wege und Entfernungen).
var position: Vector3 = Vector3.ZERO
## ID des Mitarbeiters, der hier gerade arbeitet oder gleich arbeiten wird (0 = frei).
var reserved_by: int = 0
## Zugehörige Station in der Szene (null in Tests).
var host: Object = null


func _init(p_processor: StationProcessor, p_kind: Kind = Kind.PROCESS) -> void:
	processor = p_processor
	kind = p_kind


func get_station_id() -> StringName:
	return processor.data.id


func is_free_for(worker_id: int) -> bool:
	return reserved_by == 0 or reserved_by == worker_id

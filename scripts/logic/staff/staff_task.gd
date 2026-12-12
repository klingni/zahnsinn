class_name StaffTask
extends RefCounted
## Nächste Aufgabe eines Mitarbeiters, von `StaffPlanner` bestimmt.

enum Kind {
	## Nichts zu tun: kurz warten und neu planen.
	WAIT,
	## Fertiges Werkstück an `site` abholen (`job`).
	PICK_UP,
	## Gehaltenes Werkstück an `site` einlegen.
	DELIVER,
	## An `site` Handarbeit leisten.
	OPERATE,
	## Am Auftragseingang `site` einen neuen Auftrag annehmen.
	ACCEPT_ORDER,
}

var kind: Kind = Kind.WAIT
var site: WorkSite
var job: StationJob


func _init(p_kind: Kind = Kind.WAIT, p_site: WorkSite = null, p_job: StationJob = null) -> void:
	kind = p_kind
	site = p_site
	job = p_job

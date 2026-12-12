class_name StationProcessor
extends RefCounted
## Reine Bearbeitungslogik einer Station – ohne Szene testbar.
##
## Verwaltet die Plätze (Kapazität), prüft Eingangszustände und lässt die
## Bearbeitung in Spielzeit fortschreiten.

## Wird ausgelöst, sobald ein Werkstück fertig bearbeitet ist (Ausgangszustand gesetzt).
signal job_finished(job: StationJob)
## Wird ausgelöst, wenn die Handarbeit an einem Werkstück abgeschlossen ist.
signal manual_phase_completed(job: StationJob)

var data: StationData
var jobs: Array[StationJob] = []


func _init(p_data: StationData) -> void:
	data = p_data


## Stationswerte austauschen (z. B. nach einem Ausbau). Werkstücke, die
## dadurch sofort fertig sind, werden gemeldet.
func set_data(p_data: StationData) -> void:
	data = p_data
	for job: StationJob in jobs:
		var was_finished: bool = job.finished
		job.set_data(data)
		if job.finished and not was_finished:
			_finish(job)


func has_free_slot() -> bool:
	return jobs.size() < data.capacity


## Passt das Werkstück zu diesem Arbeitsschritt?
func is_valid_input(workpiece: Workpiece) -> bool:
	return (
		workpiece != null
		and workpiece.state == data.input_state
		and workpiece.can_advance_to(data.output_state)
	)


func can_accept(workpiece: Workpiece) -> bool:
	return has_free_slot() and is_valid_input(workpiece)


## Legt ein Werkstück ein. Gibt den neuen Auftrag zurück oder null, wenn es nicht passt.
func insert(workpiece: Workpiece) -> StationJob:
	if not can_accept(workpiece):
		return null
	var job: StationJob = StationJob.new(workpiece, data)
	jobs.append(job)
	# Schritte ohne Bearbeitungszeit sind sofort fertig.
	if data.get_total_minutes() <= 0.0:
		_finish(job)
	return job


## Lässt `minutes` Spielminuten vergehen. Der Bediener kann immer nur an
## einem Werkstück gleichzeitig Handarbeit leisten; `operator_speed` ist sein
## Arbeitstempo (1.0 = Spieler, 0.0 = niemand da).
## Bei `data.sequential` (Magazin) läuft immer nur das vorderste Werkstück.
## Gibt zurück, wie viele Minuten die Maschine gelaufen ist (für Stromkosten;
## ein Ofen mit mehreren Kronen läuft trotzdem nur einmal).
func advance(minutes: float, operator_speed: float = 0.0) -> float:
	if minutes <= 0.0:
		return 0.0
	if data.sequential:
		return _advance_sequential(minutes, operator_speed)
	var machine_minutes: float = 0.0
	var operator_free: bool = operator_speed > 0.0
	var newly_manual_done: Array[StationJob] = []
	var newly_finished: Array[StationJob] = []
	for job: StationJob in jobs:
		if job.finished:
			continue
		var was_manual: bool = job.is_in_manual_phase()
		var machine_before: float = job.machine_minutes_done
		job.advance(minutes, operator_speed if operator_free and was_manual else 0.0)
		machine_minutes = maxf(machine_minutes, job.machine_minutes_done - machine_before)
		if was_manual and operator_free:
			operator_free = false
			if not job.is_in_manual_phase():
				newly_manual_done.append(job)
		if job.finished:
			newly_finished.append(job)
	# Erst nach der Schleife melden, damit Empfänger `jobs` gefahrlos ändern können.
	_report(newly_manual_done, newly_finished)
	return machine_minutes


## Magazin: Werkstücke nacheinander bearbeiten; übrige Zeit geht ans nächste.
func _advance_sequential(minutes: float, operator_speed: float) -> float:
	var remaining: float = minutes
	var machine_minutes: float = 0.0
	var newly_manual_done: Array[StationJob] = []
	var newly_finished: Array[StationJob] = []
	for job: StationJob in jobs:
		if job.finished:
			continue
		if remaining <= 0.0:
			break
		var was_manual: bool = job.is_in_manual_phase()
		var machine_before: float = job.machine_minutes_done
		remaining = job.advance(remaining, operator_speed)
		machine_minutes += job.machine_minutes_done - machine_before
		if was_manual and not job.is_in_manual_phase():
			newly_manual_done.append(job)
		if not job.finished:
			break
		newly_finished.append(job)
	_report(newly_manual_done, newly_finished)
	return machine_minutes


func _report(manual_done: Array[StationJob], finished: Array[StationJob]) -> void:
	for job: StationJob in manual_done:
		manual_phase_completed.emit(job)
	for job: StationJob in finished:
		_finish(job)


func has_finished_job() -> bool:
	for job: StationJob in jobs:
		if job.finished:
			return true
	return false


## Entnimmt das erste fertige Werkstück (oder null).
func take_finished() -> Workpiece:
	for i: int in jobs.size():
		if jobs[i].finished:
			var job: StationJob = jobs[i]
			jobs.remove_at(i)
			return job.workpiece
	return null


## Entnimmt ein bestimmtes fertiges Werkstück (oder null, wenn es nicht mehr da ist).
func take_job(job: StationJob) -> Workpiece:
	if not job.finished or not jobs.has(job):
		return null
	jobs.erase(job)
	return job.workpiece


## Erstes fertiges Werkstück, das kein Mitarbeiter reserviert hat (oder null).
func get_first_unreserved_finished() -> StationJob:
	for job: StationJob in jobs:
		if job.finished and job.reserved_by == 0:
			return job
	return null


## Entfernt einen Auftrag (z. B. wenn die Station das Werkstück selbst weitergibt).
func remove_job(job: StationJob) -> void:
	jobs.erase(job)


## Legt ein geladenes Werkstück mit Fortschritt ein (ohne Eingangsprüfung).
func restore_job(workpiece: Workpiece, manual_done: float, machine_done: float, finished: bool) -> StationJob:
	var job: StationJob = StationJob.new(workpiece, data)
	job.manual_minutes_done = manual_done
	job.machine_minutes_done = machine_done
	job.finished = finished
	jobs.append(job)
	return job


func is_operator_needed() -> bool:
	for job: StationJob in jobs:
		if job.is_in_manual_phase():
			return true
	return false


## Ist Handarbeit nötig, die gerade auch ausgeführt werden kann?
## (Im Magazin nur am vordersten Werkstück.)
func is_manual_work_ready() -> bool:
	for job: StationJob in jobs:
		if job.finished:
			continue
		if job.is_in_manual_phase():
			return true
		if data.sequential:
			return false
	return false


func _finish(job: StationJob) -> void:
	job.finished = true
	job.workpiece.advance_to(data.output_state)
	job_finished.emit(job)

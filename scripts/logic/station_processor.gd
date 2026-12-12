class_name StationProcessor
extends RefCounted
## Reine Bearbeitungslogik einer Station – ohne Szene testbar.
##
## Verwaltet die Plätze (Kapazität), prüft Eingangszustände und lässt die
## Bearbeitung in Spielzeit fortschreiten.

## Wird ausgelöst, sobald ein Werkstück fertig bearbeitet ist (Ausgangszustand gesetzt).
signal job_finished(job: StationJob)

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
## einem Werkstück gleichzeitig Handarbeit leisten.
## Gibt zurück, wie viele Minuten die Maschine gelaufen ist (für Stromkosten;
## ein Ofen mit mehreren Kronen läuft trotzdem nur einmal).
func advance(minutes: float, operator_present: bool) -> float:
	if minutes <= 0.0:
		return 0.0
	var machine_minutes: float = 0.0
	var operator_free: bool = operator_present
	var newly_finished: Array[StationJob] = []
	for job: StationJob in jobs:
		if job.finished:
			continue
		var was_manual: bool = job.is_in_manual_phase()
		var machine_before: float = job.machine_minutes_done
		job.advance(minutes, operator_free and was_manual)
		machine_minutes = maxf(machine_minutes, job.machine_minutes_done - machine_before)
		if was_manual and operator_free:
			operator_free = false
		if job.finished:
			newly_finished.append(job)
	# Erst nach der Schleife melden, damit Empfänger `jobs` gefahrlos ändern können.
	for job: StationJob in newly_finished:
		_finish(job)
	return machine_minutes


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


func _finish(job: StationJob) -> void:
	job.finished = true
	job.workpiece.advance_to(data.output_state)
	job_finished.emit(job)

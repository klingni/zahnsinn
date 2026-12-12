class_name ShippingStation
extends Station
## Kontrolle & Versand: Fertig geprüfte Kronen werden automatisch verschickt.


func _on_job_finished(job: StationJob) -> void:
	processor.remove_job(job)
	EventBus.workpiece_state_changed.emit(job.workpiece)
	EventBus.workpiece_shipped.emit(job.workpiece)
	_refresh()

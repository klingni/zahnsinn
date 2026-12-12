class_name UpgradeRules
extends RefCounted
## Wendet gekaufte Ausbauten auf Stationswerte an – ohne Szene testbar.


## Liefert eine Kopie von `base` mit allen passenden Ausbauten angewendet.
## Ohne passende Ausbauten wird `base` selbst zurückgegeben.
static func apply_to_station(base: StationData, owned: Array[UpgradeData]) -> StationData:
	var matching: Array[UpgradeData] = []
	for upgrade: UpgradeData in owned:
		if upgrade.target_station != &"" and upgrade.target_station == base.id:
			matching.append(upgrade)
	if matching.is_empty():
		return base
	var result: StationData = base.duplicate() as StationData
	for upgrade: UpgradeData in matching:
		result.machine_minutes *= upgrade.machine_speed_factor
		result.capacity += upgrade.capacity_bonus
	return result


static func can_buy(upgrade: UpgradeData, money: int, owned_ids: Array[StringName]) -> bool:
	return not owned_ids.has(upgrade.id) and money >= upgrade.price

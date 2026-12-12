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
		result.manual_minutes *= upgrade.manual_time_factor
		result.capacity += upgrade.capacity_bonus
		result.sequential = result.sequential or upgrade.enables_sequential
		result.auto_select_material = result.auto_select_material or upgrade.enables_auto_material
		result.auto_accept_orders = result.auto_accept_orders or upgrade.enables_auto_accept
	return result


## Ist die Voraussetzung (z. B. der Nebenraum) erfüllt?
static func is_unlocked(upgrade: UpgradeData, owned_ids: Array[StringName]) -> bool:
	return upgrade.requires == null or owned_ids.has(upgrade.requires.id)


static func can_buy(upgrade: UpgradeData, money: int, owned_ids: Array[StringName]) -> bool:
	return not owned_ids.has(upgrade.id) and money >= upgrade.price and is_unlocked(upgrade, owned_ids)

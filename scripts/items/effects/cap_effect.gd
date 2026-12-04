class_name CapEffect
extends ItemEffect
## No single hit takes more than a share of the wearer's whole health, whatever it is (the Stuffed Coat).
## Armor is on top of it. The tier makes the share smaller.

@export_range(0.0, 1.0, 0.01) var most: float = 0.4


func describe(for_quality: ItemQuality, _attributes: AttributeValues) -> PackedStringArray:
	return ["No single hit takes more than %d%% of your health." % roundi(_share_at(for_quality) * 100.0)]


func taken(_hit: Hit, amount: float) -> float:
	var stats: Stats = player.stats
	return minf(amount, stats.armor * stats.total_armor_strength() + stats.total_max_health() * _share_at(quality))


func _share_at(for_quality: ItemQuality) -> float:
	return most / for_quality.share_multiplier

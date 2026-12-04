class_name WardEffect
extends ItemEffect
## Swallows a magic hit whole, then rests while [member spent] runs (the Quilted Robe). Damage over time is no
## hit. The rest is a status, so taking the robe off and on again does not end it.

@export var spent: StatusData


func describe(_for_quality: ItemQuality, _attributes: AttributeValues) -> PackedStringArray:
	return ["Swallows a magic hit whole, then rests for %d s." % roundi(spent.duration)]


func taken(hit: Hit, amount: float) -> float:
	if hit.over_time or not DamageType.is_magic(hit.type) or player.statuses.has(spent.id):
		return amount
	player.statuses.apply(spent)
	return 0.0

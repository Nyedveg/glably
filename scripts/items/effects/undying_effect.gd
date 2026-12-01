class_name UndyingEffect
extends ItemEffect
## When a hit would leave the wearer under [member below] of its health, or kill it, it heals
## [member heal] of its health instead, then rests while [member spent] runs (the Undying Emblem). The
## rest is a status, so taking the emblem off and on again does not end it.

@export_range(0.0, 1.0, 0.01) var below: float = 0.1
@export_range(0.0, 1.0, 0.01) var heal: float = 0.5
@export var spent: StatusData


func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	super(new_player, new_item, new_quality)
	player.stats.last_stand = _stand


func leave() -> void:
	if player.stats.last_stand == _stand:
		player.stats.last_stand = Callable()


func describe(_for_quality: ItemQuality, _attributes: AttributeValues) -> PackedStringArray:
	return ["When a hit would leave you under %d%% health, or kill you, heal %d%% of your health instead. Then it rests for %d minutes."
		% [roundi(below * 100.0), roundi(heal * 100.0), roundi(spent.duration / 60.0)]]


func _stand(left: float) -> float:
	var most: float = player.stats.total_max_health()
	if left >= most * below or player.statuses.has(spent.id):
		return left
	player.statuses.apply(spent)
	return maxf(left, 0.0) + most * heal

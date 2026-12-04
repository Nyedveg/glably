class_name FirstHitEffect
extends ItemEffect
## The first hit that lands on the wearer in a fight deals less (the Traveller's Coat). It is ready again once
## a fight is over. The tier makes it more.

@export_range(0.0, 1.0, 0.01) var less: float = 0.35

var is_ready: bool = false


func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	super(new_player, new_item, new_quality)
	is_ready = not player.stats.is_in_combat()


func describe(for_quality: ItemQuality, _attributes: AttributeValues) -> PackedStringArray:
	return ["The first hit on you in a fight deals %d%% less." % roundi(less * for_quality.share_multiplier * 100.0)]


func step(_frame: InputFrame, _delta: float) -> void:
	is_ready = is_ready or not player.stats.is_in_combat()


func taken(hit: Hit, amount: float) -> float:
	if not is_ready or hit.over_time:
		return amount
	is_ready = false
	return amount * (1.0 - less * quality.share_multiplier)

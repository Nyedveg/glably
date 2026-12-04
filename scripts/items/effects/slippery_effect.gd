class_name SlipperyEffect
extends ItemEffect
## Every hit that lands adds a stack of a status with dodge chance, until the wearer dodges one (the Greased
## Coat). The tier makes each stack more.

@export var status: StatusData


func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	super(new_player, new_item, new_quality)
	player.stats.struck.connect(_on_struck)
	player.stats.dodged.connect(_on_dodged)


func leave() -> void:
	player.stats.struck.disconnect(_on_struck)
	player.stats.dodged.disconnect(_on_dodged)


func describe(for_quality: ItemQuality, _attributes: AttributeValues) -> PackedStringArray:
	return ["Every hit that lands: %s for %d s, up to %d times, until you dodge one." % [", ".join(status.at_tier(for_quality).bonuses.describe()), roundi(status.duration), status.max_stacks]]


func _on_struck(_source: Vector3, _type: DamageType.Kind, _is_critical: bool) -> void:
	player.statuses.apply(status.at_tier(quality), player, 1.0, quality)


func _on_dodged() -> void:
	player.statuses.remove(status.id)

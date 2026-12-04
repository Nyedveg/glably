class_name RegrowthEffect
extends ItemEffect
## When the wearer's armor breaks, a status heals a share of the health, then it rests while [member spent]
## runs (the Bark Vest). It heals over a few seconds, since health is often still full when armor breaks. The
## tier makes it more.

@export_range(0.0, 1.0, 0.01) var share: float = 0.12
## Heals one health per second before its power.
@export var status: StatusData
@export var spent: StatusData


func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	super(new_player, new_item, new_quality)
	player.stats.armor_broken.connect(_on_armor_broken)


func leave() -> void:
	player.stats.armor_broken.disconnect(_on_armor_broken)


func describe(for_quality: ItemQuality, _attributes: AttributeValues) -> PackedStringArray:
	return ["When your armor breaks, heal %d%% of your health over %d s. Then it rests for %d s." % [roundi(share * for_quality.share_multiplier * 100.0), roundi(status.duration), roundi(spent.duration)]]


func _on_armor_broken() -> void:
	if player.statuses.has(spent.id):
		return
	player.statuses.apply(spent)
	player.statuses.apply(status, player, player.stats.total_max_health() * share * quality.share_multiplier / status.duration, quality)

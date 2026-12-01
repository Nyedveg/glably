class_name GloopBodyEffect
extends ItemEffect
## Damage that gets past armor takes gloop instead of health while there is gloop: the Lich set's
## buff, for a wearer whose health is low on purpose.


func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	super(new_player, new_item, new_quality)
	player.stats.gloop_body = true


func leave() -> void:
	player.stats.gloop_body = false

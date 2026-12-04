class_name MarkSpell
extends Spell
## Sets off every mark its caster has put on enemies, at any distance and without seeing them (see
## [MarkEffect], which the worn special has).


func cast(player: Player, _source: ItemInstance) -> void:
	for effect: ItemEffect in player.effects.all():
		if effect is MarkEffect:
			(effect as MarkEffect).set_off_all()

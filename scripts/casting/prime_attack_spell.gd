class_name PrimeAttackSpell
extends Spell
## Replaces the next attack, whatever weapon is held. The tier of the special it comes from counts,
## the weapon does not.

@export var attack: AttackData


func cast(player: Player, source: ItemInstance) -> void:
	player.combat.prime(attack, source)

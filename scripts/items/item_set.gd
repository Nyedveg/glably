class_name ItemSet
extends Resource
## Items that give more together. Pieces know nothing about it; the set lists their ids.

@export var id: StringName = &""
@export var display_name: String = ""
## Ids of the items.
@export var pieces: Array[StringName] = []
## From few pieces to many. All that are reached count.
@export var bonuses: Array[SetBonus] = []
## Optional. What a character can do that wears every piece.
@export var buff: ItemEffect
## Optional. How a character looks that wears every piece.
@export var appearance: SetAppearance


## Returns what this many pieces give together, scaled by a tier.
func bonuses_for(count: int, quality: ItemQuality) -> StatBonuses:
	var total: StatBonuses = StatBonuses.new()
	for bonus: SetBonus in bonuses:
		if count >= bonus.pieces:
			total.add(bonus.bonuses.scaled(quality.multiplier, quality.share_multiplier))
	return total

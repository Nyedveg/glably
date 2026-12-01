class_name KillStatusEffect
extends ItemEffect
## Every kill of the wearer gives it a status, anew each time, for longer at higher tiers (the Fizzy
## Cork).

@export var status: StatusData
## The status's time at F as a share of its own; times the tier's multiplier.
@export var duration_share: float = 0.5


func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	super(new_player, new_item, new_quality)
	player.records.killed_one.connect(_on_killed)


func leave() -> void:
	player.records.killed_one.disconnect(_on_killed)


func describe(for_quality: ItemQuality, _attributes: AttributeValues) -> PackedStringArray:
	return ["Every kill makes you %s for %s s." % [status.display_name, AttributeValues.number(status.duration * duration_share * for_quality.multiplier, 1)]]


func _on_killed(_victim: Node) -> void:
	player.statuses.apply(status, player, 1.0, quality, duration_share * quality.multiplier)

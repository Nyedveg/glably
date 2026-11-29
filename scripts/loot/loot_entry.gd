class_name LootEntry
extends Resource
## An item in a [LootTable], and how often it drops relative to the others.

@export var item: ItemData
@export var weight: float = 1.0
## Optional. Always drops at this tier.
@export var quality: ItemQuality

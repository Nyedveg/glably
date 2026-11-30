class_name LootTable
extends Resource
## What can drop. Rolls come from the caller's generator, so the same seed drops the same.

@export var entries: Array[LootEntry] = []
## Items per kill on average, without luck.
@export var amount: float = 0.5


## Rolls for items. [param drop_amount] and [param drop_quality] come from the killer, see
## [method Stats.total_drop_amount] and [method Stats.total_drop_quality].
func roll(random: RandomNumberGenerator, drop_amount: float, drop_quality: float) -> Array[ItemInstance]:
	var expected: float = amount * (1.0 + drop_amount)
	var count: int = floori(expected)
	if random.randf() < expected - count:
		count += 1
	var items: Array[ItemInstance] = []
	for i: int in count:
		var entry: LootEntry = _roll_entry(random)
		if entry != null:
			var tier: ItemQuality = entry.quality if entry.quality != null else roll_quality(random, drop_quality)
			if entry.item is ConsumableData and (entry.item as ConsumableData).has_size():
				# Equal sizes always stack.
				tier = ConsumableData.tier_of_size(ConsumableData.size_of(tier))
			var item: ItemInstance = ItemInstance.create(entry.item, tier)
			item.roll_skin(random)
			items.append(item)
	return merge_oozes(items)


## Oozes of one attribute become one, whose size holds all their points.
static func merge_oozes(items: Array[ItemInstance]) -> Array[ItemInstance]:
	var merged: Array[ItemInstance] = []
	var first_of: Dictionary[ItemData, ItemInstance] = {}
	for item: ItemInstance in items:
		var ooze: ConsumableData = item.data as ConsumableData
		if ooze == null or not ooze.is_ooze:
			merged.append(item)
		elif not first_of.has(ooze):
			first_of[ooze] = item
			merged.append(item)
		else:
			var points: int = ConsumableData.points_of(first_of[ooze].quality) + ConsumableData.points_of(item.quality)
			first_of[ooze].quality = ConsumableData.tier_of_points(points)
	return merged


## Returns one item of the table by weight, or null for an empty table.
func pick_item(random: RandomNumberGenerator) -> ItemData:
	var entry: LootEntry = _roll_entry(random)
	return entry.item if entry != null else null


func _roll_entry(random: RandomNumberGenerator) -> LootEntry:
	var weights: PackedFloat32Array = []
	for entry: LootEntry in entries:
		weights.append(entry.weight)
	return entries[random.rand_weighted(weights)] if not entries.is_empty() else null


## Rolls for a tier.
static func roll_quality(random: RandomNumberGenerator, drop_quality: float) -> ItemQuality:
	var qualities: Array[ItemQuality] = ItemQuality.all()
	var weights: PackedFloat32Array = []
	for quality: ItemQuality in qualities:
		weights.append(quality.weight_with(drop_quality))
	return qualities[random.rand_weighted(weights)]

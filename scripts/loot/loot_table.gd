class_name LootTable
extends Resource
## What can drop. Rolls come from the caller's generator, so the same seed drops the same.

@export var entries: Array[LootEntry] = []
## Items per kill on average, without luck.
@export var amount: float = 0.5


## Rolls for items. [param drop_amount] and [param drop_quality] come from the killer, see
## [method Stats.total_drop_amount] and [method Stats.total_drop_quality]. Rolled tiers are at most
## [param highest] (-1 for any) and never below [param lowest], by rank.
func roll(random: RandomNumberGenerator, drop_amount: float, drop_quality: float, highest: int = -1, lowest: int = 0) -> Array[ItemInstance]:
	var expected: float = amount * (1.0 + drop_amount)
	var count: int = floori(expected)
	if random.randf() < expected - count:
		count += 1
	var items: Array[ItemInstance] = []
	for i: int in count:
		var item: ItemInstance = roll_one(random, drop_quality, highest, lowest)
		if item != null:
			items.append(item)
	return merge_oozes(items)


## Rolls exactly one item, its tier as in [method roll]; null for an empty table.
func roll_one(random: RandomNumberGenerator, drop_quality: float, highest: int = -1, lowest: int = 0) -> ItemInstance:
	var entry: LootEntry = _roll_entry(random)
	if entry == null:
		return null
	var tier: ItemQuality = entry.quality if entry.quality != null else roll_quality(random, drop_quality, lowest)
	if highest >= 0 and tier.rank > highest:
		tier = ItemQuality.all()[highest]
	if not entry.item.exists_at(tier):
		# Too low for this one (see ItemData.lowest_tier): something else of the table at this tier.
		entry = _roll_entry(random, tier)
		if entry == null:
			return null
	if tier.rank > entry.item.top_rank():
		tier = ItemQuality.all()[entry.item.top_rank()]
	if entry.item is ConsumableData and (entry.item as ConsumableData).has_size():
		# Equal sizes always stack.
		tier = ConsumableData.tier_of_size(ConsumableData.size_of(tier))
	if entry.item.boss_tier != null:
		# A boss's own item drops at its tier only, whatever the caps.
		tier = entry.item.boss_tier
	var item: ItemInstance = ItemInstance.create(entry.item, tier)
	item.roll_skin(random)
	return item


## Oozes of one attribute become one, whose size holds all their points.
static func merge_oozes(items: Array[ItemInstance]) -> Array[ItemInstance]:
	var merged: Array[ItemInstance] = []
	var first_of: Dictionary[ConsumableData, ItemInstance] = {}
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


## Picks an entry by weight; with [param at], only among those that exist at that tier. Null if none.
func _roll_entry(random: RandomNumberGenerator, at: ItemQuality = null) -> LootEntry:
	var weights: PackedFloat32Array = []
	var total: float = 0.0
	for entry: LootEntry in entries:
		var allowed: bool = at == null or (entry.quality == null and entry.item.exists_at(at))
		weights.append(entry.weight if allowed else 0.0)
		total += weights[-1]
	return entries[random.rand_weighted(weights)] if total > 0.0 else null


## Rolls for a tier, never below [param lowest] by rank.
static func roll_quality(random: RandomNumberGenerator, drop_quality: float, lowest: int = 0) -> ItemQuality:
	var qualities: Array[ItemQuality] = ItemQuality.all()
	var weights: PackedFloat32Array = []
	for quality: ItemQuality in qualities:
		weights.append(quality.weight_with(drop_quality) if quality.rank >= lowest else 0.0)
	return qualities[random.rand_weighted(weights)]

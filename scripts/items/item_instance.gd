class_name ItemInstance
extends RefCounted
## One concrete item. The id identifies it in commands.

static var _next_uid: int = 1

var uid: int = 0
var data: ItemData
var quality: ItemQuality
## How many lie on top of each other. Only consumables do.
var count: int = 1
## Which piece of the [ArtifactSkin] this copy got, and which version of it. Only looks.
var pattern: int = 0
var version: int = 0


## Makes a new item with a fresh id. Without a quality it has the lowest one.
static func create(item_data: ItemData, item_quality: ItemQuality = null) -> ItemInstance:
	var instance: ItemInstance = ItemInstance.new()
	instance.uid = _next_uid
	instance.data = item_data
	instance.quality = item_quality if item_quality != null else ItemQuality.lowest()
	# A boss's own item drops only at its tier (see LootTable.roll_one) and never exists below it; the
	# Blacksmith may raise it. A rankless one is always at the lowest.
	if item_data.boss_tier != null and instance.quality.rank < item_data.boss_tier.rank:
		instance.quality = item_data.boss_tier
	# Nor below its lowest tier (the creative menu, a save, a test asking for less get that tier).
	if not item_data.exists_at(instance.quality):
		instance.quality = ItemQuality.all()[item_data.bottom_rank()]
	if item_data is ConsumableData and (item_data as ConsumableData).rankless:
		instance.quality = ItemQuality.lowest()
	_next_uid += 1
	return instance


## Returns true if another item can be put on top of this one: the same consumable that stacks, of
## the same size, or of the same tier where it keeps one (letters).
func stacks_with(other: ItemInstance) -> bool:
	if not data is ConsumableData or (data as ConsumableData).max_stack <= 1 or other == self or data != other.data:
		return false
	return quality == other.quality if has_tier() else ConsumableData.size_of(quality) == ConsumableData.size_of(other.quality)


## Returns true if another item is the same thing to look at and to wear: kind, tier and pattern.
func looks_like(other: ItemInstance) -> bool:
	return data == other.data and quality == other.quality and pattern == other.pattern and version == other.version


## How many fit in one cell or slot.
func stack_limit() -> int:
	return (data as ConsumableData).max_stack if data is ConsumableData else 1


## Returns false for consumables with a size instead, and for rankless ones; scrolls and cantrips
## have a tier.
func has_tier() -> bool:
	return not data is ConsumableData or not ((data as ConsumableData).has_size() or (data as ConsumableData).rankless)


## The colour of its frame and name: that of its tier, or of the size's tiers.
func color() -> Color:
	return quality.color


## Takes as many from another item as fit.
func take_from(other: ItemInstance) -> void:
	var moved: int = mini(stack_limit() - count, other.count)
	count += moved
	other.count -= moved


## Gives a new item with a skin its pattern. Does nothing, and rolls nothing, for others.
func roll_skin(random: RandomNumberGenerator) -> void:
	if data.skin != null:
		pattern = random.randi_range(0, ArtifactSkin.PATTERNS - 1)
		version = data.skin.roll_version(random)


## Returns the name; for consumables with their size.
func title() -> String:
	var consumable: ConsumableData = data as ConsumableData
	return consumable.name_of(quality) if consumable != null else data.display_name


## Returns the pattern number and the version, e.g. "Pattern 417, Molten". Empty without a skin.
func skin_title() -> String:
	return data.skin.describe(pattern, version) if data.skin != null else ""


## Returns the bonuses while equipped, or null.
func bonuses() -> StatBonuses:
	return data.bonuses_at(quality)


## Builds its model with its skin. Null if it has none.
func create_model() -> Node3D:
	if data.model == null:
		return null
	var model: Node3D = data.model.instantiate() as Node3D
	if data.skin != null:
		data.skin.apply(model, pattern, version)
	if data is ConsumableData:
		(data as ConsumableData).dress(model, quality)
	return model

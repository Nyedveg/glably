class_name ItemInstance
extends RefCounted
## One concrete item. The id identifies it in commands.

static var _next_uid: int = 1

var uid: int = 0
var data: ItemData
var quality: ItemQuality
## How many lie on top of each other. Only consumables do.
var count: int = 1
## Scrolls written into this tome, in the order of its pages.
var written: Array[ItemInstance] = []
## Which piece of the [ArtifactSkin] this copy got, and which version of it. Only looks.
var pattern: int = 0
var version: int = 0


## Makes a new item with a fresh id. Without a quality it has the lowest one.
static func create(item_data: ItemData, item_quality: ItemQuality = null) -> ItemInstance:
	var instance: ItemInstance = ItemInstance.new()
	instance.uid = _next_uid
	instance.data = item_data
	instance.quality = item_quality if item_quality != null else ItemQuality.lowest()
	_next_uid += 1
	return instance


## Returns true if another item can be put on top of this one: the same consumable, of the same size.
func stacks_with(other: ItemInstance) -> bool:
	return ConsumableData.MAX_STACK > 1 and other != self and data is ConsumableData and data == other.data and ConsumableData.size_of(quality) == ConsumableData.size_of(other.quality)


## Returns false for consumables, which have a size instead.
func has_tier() -> bool:
	return not data is ConsumableData


## The colour of its frame and name: that of its tier, or of the size's tiers.
func color() -> Color:
	return quality.color


## Takes as many from another item as fit.
func take_from(other: ItemInstance) -> void:
	var moved: int = mini(ConsumableData.MAX_STACK - count, other.count)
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

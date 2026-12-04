class_name CharacterSave
extends RefCounted
## One character as data, for its slot on disk: class, level, oozes, records and items, also those in its own
## chests of the vault (the shared ones are kept by [SaveSlots] beside the slots). Nothing that
## only lasts a life is kept (health, statuses, builds, the place). [method dict_of] writes a player
## down, [method from_dict] reads it back, [method Player.queue_character] plays it.
##
## The file is untrusted, like commands: [method from_dict] checks every value and leaves out what
## does not fit. Only an unknown class makes the whole character unreadable.

## Written into every file. Older formats are not read back (no backward compatibility until release).
const VERSION: int = 1
const ITEM_FOLDER: String = "res://resources/items/"
## Kinds of kills a file may hold, and how long a kind's name may be.
const MAX_KINDS: int = 32
const MAX_NAME: int = 40

var character_class: CharacterClass
var level: int = 1
var xp: float = 0.0
var renown: int = 0
var oozes: AttributeValues = AttributeValues.new()
var damage_dealt: float = 0.0
var monsters_killed: int = 0
var bosses_killed: int = 0
var distance_walked: float = 0.0
var kills: Dictionary[String, int] = {}
var drops: Dictionary[int, int] = {}
var consumables_dropped: int = 0
var worn: Dictionary[Equipment.Slot, ItemInstance] = {}
## Items in the bag and their top left cells.
var bag: Dictionary[ItemInstance, Vector2i] = {}
## The same for each of its own chests in the vault.
var chests: Array[Dictionary] = []


## Writes down the character a player plays. Changes nothing.
static func dict_of(player: Player) -> Dictionary:
	var eaten: Dictionary = {}
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		eaten[_kind_key(kind)] = player.attributes.oozes.get_value(kind)
	var worn_items: Dictionary = {}
	for slot: Equipment.Slot in Equipment.KIND_OF:
		var item: ItemInstance = player.inventory.equipment.get_item(slot)
		if item != null:
			worn_items[_slot_key(slot)] = item_dict(item)
	var bag_items: Array = grid_list(player.inventory.bag)
	# A trade with another machine may have some in its hands for a moment.
	var held: Dictionary[ItemInstance, Vector2i] = player.trading.held()
	for item: ItemInstance in held:
		bag_items.append(_bag_entry(item, held[item]))
	var records: Records = player.records
	return {
		"version": VERSION,
		"class": String(player.character_class.id),
		"level": player.progression.level,
		"xp": player.progression.xp,
		"renown": player.progression.renown,
		"oozes": eaten,
		"records": {
			"damage_dealt": records.damage_dealt,
			"monsters_killed": records.monsters_killed,
			"bosses_killed": records.bosses_killed,
			"distance_walked": records.distance_walked,
			"kills": records.kills.duplicate(),
			"drops": _drops_dict(records.drops),
			"consumables_dropped": records.consumables_dropped,
		},
		"worn": worn_items,
		"bag": bag_items,
		"vault": player.inventory.personal.map(func(chest: InventoryGrid) -> Array: return grid_list(chest)),
	}


## What others see of a character, in the same form: class, level, oozes and what it wears. No bag, no
## vault, no hotbar, no records.
static func look_of(player: Player) -> Dictionary:
	var look: Dictionary = dict_of(player)
	for part: String in ["bag", "vault", "records", "xp"]:
		look.erase(part)
	for slot: Equipment.Slot in Hotbar.SLOTS:
		(look["worn"] as Dictionary).erase(_slot_key(slot))
	return look


## Reads a character back, or returns null if its class is unknown. Items get new ids.
static func from_dict(data: Dictionary) -> CharacterSave:
	var found: CharacterClass = ClassRegistry.find(StringName(str(data.get("class", ""))))
	if found == null:
		return null
	var save: CharacterSave = CharacterSave.new()
	save.character_class = found
	# Progression keeps level and experience within what the config allows.
	save.level = _int(data.get("level"), 1)
	save.xp = _number(data.get("xp"))
	save.renown = _int(data.get("renown"), 0)
	var eaten: Dictionary = _dict(data.get("oozes"))
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		var most: float = found.max_attributes.get_value(kind)
		save.oozes.set_value(kind, clampf(floorf(_number(eaten.get(_kind_key(kind)))), 0.0, most))
	var records: Dictionary = _dict(data.get("records"))
	save.damage_dealt = maxf(_number(records.get("damage_dealt")), 0.0)
	save.monsters_killed = maxi(_int(records.get("monsters_killed"), 0), 0)
	save.bosses_killed = maxi(_int(records.get("bosses_killed"), 0), 0)
	save.distance_walked = maxf(_number(records.get("distance_walked")), 0.0)
	save._read_tallies(records)
	var worn_items: Dictionary = _dict(data.get("worn"))
	for slot: Equipment.Slot in Equipment.KIND_OF:
		var item: ItemInstance = item_from(worn_items.get(_slot_key(slot)))
		if item != null and item.data.kind == Equipment.KIND_OF[slot]:
			save.worn[slot] = item
	save.bag = bag_from(data.get("bag") as Array if data.get("bag") is Array else [])
	save.chests = chests_from(data.get("vault"))
	return save


## Chests of a vault as data, and back: at most [constant InventoryCommand.MOST_CHESTS], what is no item left out.
static func chests_from(value: Variant) -> Array[Dictionary]:
	var chests_read: Array[Dictionary] = []
	for entries: Variant in (value as Array if value is Array else []).slice(0, InventoryCommand.MOST_CHESTS):
		chests_read.append(bag_from(entries as Array if entries is Array else []))
	return chests_read


## A grid of items as data, and back: what is no item is left out.
static func grid_list(grid: InventoryGrid) -> Array:
	return grid.items().map(func(item: ItemInstance) -> Dictionary: return _bag_entry(item, grid.cell_of(item)))


static func bag_from(entries: Array) -> Dictionary[ItemInstance, Vector2i]:
	var items_at: Dictionary[ItemInstance, Vector2i] = {}
	for entry: Variant in entries:
		var item: ItemInstance = item_from(_dict(entry).get("item"))
		var cell: Array = _dict(entry).get("cell") as Array if _dict(entry).get("cell") is Array else []
		if item != null:
			# The inventory puts an item without a valid cell anywhere.
			items_at[item] = Vector2i(_int(cell[0], -1), _int(cell[1], -1)) if cell.size() == 2 else InventoryGrid.NO_CELL
	return items_at


static func _bag_entry(item: ItemInstance, cell: Vector2i) -> Dictionary:
	return {"cell": [cell.x, cell.y], "item": item_dict(item)}


## Kills by kind and drops by tier, every key and count checked: at most [constant MAX_KINDS] kinds
## with short names, known tiers only, counts from 0.
func _read_tallies(records: Dictionary) -> void:
	var kill_data: Dictionary = _dict(records.get("kills"))
	for key: Variant in kill_data:
		var kind: String = str(key).strip_edges()
		if key is String and not kind.is_empty() and kind.length() <= MAX_NAME and kills.size() < MAX_KINDS:
			kills[kind] = maxi(_int(kill_data[key], 0), 0)
	var drop_data: Dictionary = _dict(records.get("drops"))
	for key: Variant in drop_data:
		var text: String = str(key)
		if text.is_valid_int() and int(text) >= 0 and int(text) < ItemQuality.all().size():
			drops[int(text)] = maxi(_int(drop_data[key], 0), 0)
	consumables_dropped = maxi(_int(records.get("consumables_dropped"), 0), 0)


## Drops by tier with the ranks as text, as JSON keeps keys.
static func _drops_dict(drops_by_rank: Dictionary[int, int]) -> Dictionary:
	var result: Dictionary = {}
	for rank: int in drops_by_rank:
		result[str(rank)] = drops_by_rank[rank]
	return result


## How far the character has come, in a few words: its level, or its renown once it gathers some,
## since that already means the highest level.
func standing() -> String:
	return "Renown %d" % renown if renown > 0 else "Level %d" % level


## Every item of the character, worn ones first.
func items() -> Array[ItemInstance]:
	var result: Array[ItemInstance] = worn.values()
	result.append_array(bag.keys())
	return result


## One item as data.
static func item_dict(item: ItemInstance) -> Dictionary:
	return {
		"id": String(item.data.id),
		"tier": ItemQuality.all().find(item.quality),
		"count": item.count,
		"pattern": item.pattern,
		"version": item.version,
	}


## Returns the item, with a new id, or null if it is unknown or nonsense.
static func item_from(value: Variant) -> ItemInstance:
	var data: Dictionary = _dict(value)
	var id: String = str(data.get("id", ""))
	var path: String = ITEM_FOLDER + id + ".tres"
	if not id.is_valid_ascii_identifier() or not ResourceLoader.exists(path):
		return null
	var item_data: ItemData = load(path) as ItemData
	if item_data == null or item_data.id != StringName(id):
		return null
	var tiers: Array[ItemQuality] = ItemQuality.all()
	var item: ItemInstance = ItemInstance.create(item_data, tiers[clampi(_int(data.get("tier"), 0), 0, tiers.size() - 1)])
	if item_data is ConsumableData:
		item.count = clampi(_int(data.get("count"), 1), 1, item.stack_limit())
	if item_data.skin != null:
		item.pattern = clampi(_int(data.get("pattern"), 0), 0, ArtifactSkin.PATTERNS - 1)
		item.version = clampi(_int(data.get("version"), 0), 0, maxi(item_data.skin.versions.size() - 1, 0))
	return item


## Slots are written by name, so that a new slot in the middle does not move the others.
static func _slot_key(slot: Equipment.Slot) -> String:
	return String(Equipment.Slot.find_key(slot)).to_lower()


static func _kind_key(kind: AttributeValues.Kind) -> String:
	return String(AttributeValues.Kind.find_key(kind)).to_lower()


static func _dict(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


## JSON gives every number as a float.
static func _number(value: Variant) -> float:
	var number: float = float(value) if value is float or value is int else 0.0
	return number if is_finite(number) else 0.0


static func _int(value: Variant, fallback: int) -> int:
	if not (value is float or value is int) or not is_finite(float(value)):
		return fallback
	return int(clampf(float(value), -1.0e9, 1.0e9))

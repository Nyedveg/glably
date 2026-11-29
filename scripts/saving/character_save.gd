class_name CharacterSave
extends RefCounted
## One character as data, for its slot on disk: class, level, oozes, records and items. Nothing that
## only lasts a life is kept (health, statuses, builds, the place). [method dict_of] writes a player
## down, [method from_dict] reads it back, [method Player.queue_character] plays it.
##
## The file is untrusted, like commands: [method from_dict] checks every value and leaves out what
## does not fit. Only an unknown class makes the whole character unreadable.

## Raised when the format changes, so that older files can still be read.
const VERSION: int = 1
const ITEM_FOLDER: String = "res://resources/items/"

var character_class: CharacterClass
var level: int = 1
var xp: float = 0.0
var renown: int = 0
var oozes: AttributeValues = AttributeValues.new()
var damage_dealt: float = 0.0
var monsters_killed: int = 0
var bosses_killed: int = 0
var distance_walked: float = 0.0
var worn: Dictionary[Equipment.Slot, ItemInstance] = {}
## Items in the bag and their top left cells.
var bag: Dictionary[ItemInstance, Vector2i] = {}


## Writes down the character a player plays. Changes nothing.
static func dict_of(player: Player) -> Dictionary:
	var eaten: Dictionary = {}
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		eaten[_kind_key(kind)] = player.attributes.oozes.get_value(kind)
	var worn_items: Dictionary = {}
	for slot: Equipment.Slot in Equipment.KIND_OF:
		var item: ItemInstance = player.inventory.equipment.get_item(slot)
		if item != null:
			worn_items[_slot_key(slot)] = _item_dict(item)
	var bag_items: Array = []
	for item: ItemInstance in player.inventory.bag.items():
		var cell: Vector2i = player.inventory.bag.cell_of(item)
		bag_items.append({"cell": [cell.x, cell.y], "item": _item_dict(item)})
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
		},
		"worn": worn_items,
		"bag": bag_items,
	}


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
	var worn_items: Dictionary = _dict(data.get("worn"))
	for slot: Equipment.Slot in Equipment.KIND_OF:
		var item: ItemInstance = _item_from(worn_items.get(_slot_key(slot)), true)
		if item != null:
			save.worn[slot] = item
			save._add_spares(item, worn_items.get(_slot_key(slot)))
	var bag_items: Array = data.get("bag") as Array if data.get("bag") is Array else []
	for entry: Variant in bag_items:
		var item: ItemInstance = _item_from(_dict(entry).get("item"), true)
		var cell: Array = _dict(entry).get("cell") as Array if _dict(entry).get("cell") is Array else []
		if item != null:
			# The inventory puts an item without a valid cell anywhere.
			save.bag[item] = Vector2i(_int(cell[0], -1), _int(cell[1], -1)) if cell.size() == 2 else InventoryGrid.NO_CELL
			save._add_spares(item, _dict(entry).get("item"))
	return save


## A stack of an older file comes back as single consumables, the rest anywhere in the bag (or on the
## ground, if it is full), at most as many as a stack held then.
func _add_spares(item: ItemInstance, value: Variant) -> void:
	if not item.data is ConsumableData:
		return
	var count: int = clampi(_int(_dict(value).get("count"), 1), 1, ConsumableData.OLD_STACK)
	for i: int in count - item.count:
		bag[ItemInstance.create(item.data, item.quality)] = InventoryGrid.NO_CELL


## How far the character has come, in a few words: its level, or its renown once it gathers some,
## since that already means the highest level.
func standing() -> String:
	return "Renown %d" % renown if renown > 0 else "Level %d" % level


## Every item of the character, worn ones first.
func items() -> Array[ItemInstance]:
	var result: Array[ItemInstance] = worn.values()
	result.append_array(bag.keys())
	return result


static func _item_dict(item: ItemInstance) -> Dictionary:
	var written: Array = []
	for scroll: ItemInstance in item.written:
		written.append(_item_dict(scroll))
	return {
		"id": String(item.data.id),
		"tier": ItemQuality.all().find(item.quality),
		"count": item.count,
		"pattern": item.pattern,
		"version": item.version,
		"written": written,
	}


## Returns the item, or null if it is unknown. Scrolls in a tome are read only at the top, so that
## a file cannot nest them.
static func _item_from(value: Variant, may_hold_scrolls: bool) -> ItemInstance:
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
		item.count = clampi(_int(data.get("count"), 1), 1, ConsumableData.MAX_STACK)
	if item_data.skin != null:
		item.pattern = clampi(_int(data.get("pattern"), 0), 0, ArtifactSkin.PATTERNS - 1)
		item.version = clampi(_int(data.get("version"), 0), 0, maxi(item_data.skin.versions.size() - 1, 0))
	var tome: TomeData = item_data as TomeData
	if tome != null and may_hold_scrolls and data.get("written") is Array:
		for entry: Variant in data.get("written") as Array:
			var scroll: ItemInstance = _item_from(entry, false)
			if scroll != null and tome.reason_against(item, scroll).is_empty():
				item.written.append(scroll)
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

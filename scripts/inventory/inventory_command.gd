class_name InventoryCommand
extends RefCounted
## A request to change the inventory. Queued on the player and applied inside the tick, so a
## server can receive and check it like any other input.

## Appended only: the order is part of what is sent. USE is carried out by the [Hotbar], not by
## [method Inventory.apply]. INSCRIBE wrote a scroll into a tome; tomes are gone, so it is refused. MOVE_TO_CHEST
## puts an item into one of the vault's chests; out of one it goes like any other, with MOVE_TO_BAG or MOVE_TO_SLOT.
enum Type { MOVE_TO_BAG, MOVE_TO_SLOT, DROP, INSCRIBE, USE, MOVE_TO_CHEST }

## Lets the inventory choose the slot.
const ANY_SLOT: int = -1
## No vault has more chests than this; a command for another one is nonsense.
const MOST_CHESTS: int = 16

var type: Type = Type.DROP
var uid: int = 0
## Target cell, or [constant InventoryGrid.NO_CELL] for the first free one.
var cell: Vector2i = InventoryGrid.NO_CELL
## Target [enum Equipment.Slot], or [constant ANY_SLOT].
var slot: int = ANY_SLOT
## Target chest of the vault for MOVE_TO_CHEST, see [method Inventory.chests].
var chest: int = 0


static func to_bag(item: ItemInstance, to_cell: Vector2i = InventoryGrid.NO_CELL) -> InventoryCommand:
	var command: InventoryCommand = InventoryCommand.new()
	command.type = Type.MOVE_TO_BAG
	command.uid = item.uid
	command.cell = to_cell
	return command


static func to_slot(item: ItemInstance, to: int = ANY_SLOT) -> InventoryCommand:
	var command: InventoryCommand = InventoryCommand.new()
	command.type = Type.MOVE_TO_SLOT
	command.uid = item.uid
	command.slot = to
	return command


## Into one of the vault's chests, at a cell or the first free one.
static func to_chest(item: ItemInstance, to: int, to_cell: Vector2i = InventoryGrid.NO_CELL) -> InventoryCommand:
	var command: InventoryCommand = InventoryCommand.new()
	command.type = Type.MOVE_TO_CHEST
	command.uid = item.uid
	command.chest = to
	command.cell = to_cell
	return command


static func drop(item: ItemInstance) -> InventoryCommand:
	var command: InventoryCommand = InventoryCommand.new()
	command.type = Type.DROP
	command.uid = item.uid
	return command


## Uses a consumable where it is, in the bag or in the hotbar.
static func use(item: ItemInstance) -> InventoryCommand:
	var command: InventoryCommand = InventoryCommand.new()
	command.type = Type.USE
	command.uid = item.uid
	return command


## Returns a plain dictionary, suitable for sending over the network.
func to_dict() -> Dictionary:
	return {"type": type, "uid": uid, "cell": cell, "slot": slot, "chest": chest}


## Builds a command from untrusted data. Returns null if it makes no sense.
static func from_dict(data: Dictionary) -> InventoryCommand:
	var raw_type: Variant = data.get("type")
	var raw_uid: Variant = data.get("uid")
	var raw_cell: Variant = data.get("cell", InventoryGrid.NO_CELL)
	var raw_slot: Variant = data.get("slot", ANY_SLOT)
	var raw_chest: Variant = data.get("chest", 0)
	if not (raw_type is int and raw_uid is int and raw_cell is Vector2i and raw_slot is int and raw_chest is int):
		return null
	var type_value: int = raw_type
	var slot_value: int = raw_slot
	var chest_value: int = raw_chest
	if type_value not in Type.values() or (slot_value != ANY_SLOT and slot_value not in Equipment.Slot.values()) 		or chest_value < 0 or chest_value >= MOST_CHESTS:
		return null
	var command: InventoryCommand = InventoryCommand.new()
	command.type = type_value as Type
	command.uid = raw_uid
	command.cell = raw_cell
	command.slot = slot_value
	command.chest = chest_value
	return command

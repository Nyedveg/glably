class_name Hotbar
extends Node
## Uses what is in the consumable slots, and consumables in the bag that are clicked with Shift. Scrolls
## and cantrips are not used here but cast with their command (see [CastController]); their key only says
## so.

## Something was used: from this slot of the hotbar, or -1 from the bag.
signal used(index: int)
## A use was refused: a spell's key, which only says how to cast it, or what is not needed now.
signal refused

const SLOTS: Array[Equipment.Slot] = [
	Equipment.Slot.CONSUMABLE_1, Equipment.Slot.CONSUMABLE_2, Equipment.Slot.CONSUMABLE_3,
	Equipment.Slot.CONSUMABLE_4, Equipment.Slot.CONSUMABLE_5, Equipment.Slot.CONSUMABLE_6,
	Equipment.Slot.CONSUMABLE_7, Equipment.Slot.CONSUMABLE_8, Equipment.Slot.CONSUMABLE_9,
]
## The notice for a spell's key. The action in braces is drawn as its key, see [NoticeLabel].
const CAST_HINT: String = "Hold {cast} to cast this spell"
## Letters are only for the Blacksmith.
const SCRAP_HINT: String = "Bring it to the Blacksmith"

@export var player: Player
## Seconds between two uses, whatever is used.
@export var interval: float = 1.0

var wait_left: float = 0.0


## Processes one tick.
func step(frame: InputFrame, delta: float) -> void:
	wait_left = maxf(wait_left - delta, 0.0)
	for i: int in SLOTS.size():
		if frame.is_pressed(InputActions.USE[i]):
			_use(i)


## Returns what is in a slot, or null.
func item_in(index: int) -> ItemInstance:
	return player.inventory.equipment.get_item(SLOTS[index])


## Ends the wait, e.g. on respawn.
func reset() -> void:
	wait_left = 0.0


## Uses an owned consumable wherever it is, with the same wait as the slots. Returns true if it was
## used.
func use_item(uid: int) -> bool:
	var item: ItemInstance = player.inventory.find(uid)
	if item == null or not item.data is ConsumableData:
		return false
	var slot: int = player.inventory.equipment.slot_of(item)
	return _use_item(item, SLOTS.find(slot) if slot >= 0 else -1)


func _use(index: int) -> void:
	var item: ItemInstance = item_in(index)
	if item != null:
		_use_item(item, index)


func _use_item(item: ItemInstance, index: int) -> bool:
	var consumable: ConsumableData = item.data as ConsumableData
	if player.stats.is_dead():
		return false
	if consumable.spell != null:
		player.inventory.message.emit(CAST_HINT)
		refused.emit()
		return false
	if consumable.is_scrap:
		player.inventory.message.emit(SCRAP_HINT)
		refused.emit()
		return false
	if wait_left > 0.0:
		return false
	if not consumable.is_useful(player):
		player.inventory.message.emit("Not needed now")
		refused.emit()
		return false
	wait_left = interval
	consumable.use(player, item.quality)
	player.inventory.use_one(item)
	used.emit(index)
	return true

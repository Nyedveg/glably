class_name Inventory
extends Node
## Bag and equipment of one character. Every change either happens completely or not at all.

## Everything that is owned at one moment.
class State extends RefCounted:
	var bag: Dictionary = {}
	var worn: Dictionary[Equipment.Slot, ItemInstance] = {}
	var counts: Dictionary[ItemInstance, int] = {}


## What wearing an item would do.
class Preview extends RefCounted:
	var bonuses: StatBonuses
	var complete_set: ItemSet


signal changed
signal equipment_changed(slot: Equipment.Slot, item: ItemInstance)
## An item left the inventory and should appear on the ground.
signal dropped(item: ItemInstance)
## Short notice for the player.
signal message(text: String)

@export var bag_size: Vector2i = Vector2i(9, 5)
## Decides which items can be worn.
@export var character_class: StringName = &"assassin"

var bag: InventoryGrid
var equipment: Equipment = Equipment.new()

var _reason: String = ""


func _ready() -> void:
	bag = InventoryGrid.new(bag_size)


## Puts a new item into the bag, on top of equal ones if possible. Returns false if there is no room
## for all of it.
func pick_up(item: ItemInstance) -> bool:
	_stack(item)
	var fits: bool = item.count <= 0 or bag.add(item)
	if not fits:
		message.emit("Bag is full")
	changed.emit()
	return fits


## Gives owned items for a new one, as a merchant asks: [param taken] says how many of each go
## (stacks shrink, the rest goes whole), and [param reward] comes in like [method pick_up], into the
## room the taken items leave: where it does not fit as the bag lies, the bag is packed anew, and a
## consumable may take a free hotbar slot. All of it or nothing: returns false and changes nothing if
## something is missing or the reward does not fit even so.
func exchange(taken: Dictionary[ItemInstance, int], reward: ItemInstance) -> bool:
	var state: State = _save()
	var worn_before: Dictionary[Equipment.Slot, ItemInstance] = equipment.snapshot()
	for item: ItemInstance in taken:
		if find(item.uid) != item or taken[item] < 1 or taken[item] > item.count:
			_restore(state)
			message.emit("Something is missing")
			return false
		item.count -= taken[item]
		if item.count <= 0:
			bag.remove(item)
			equipment.remove(item)
	_stack(reward)
	if reward.count > 0 and not bag.add(reward) and not _repack_with(reward) and not _to_free_hotbar_slot(reward):
		_restore(state)
		message.emit("Bag is full")
		return false
	_announce(worn_before)
	return true


## Packs the whole bag anew, the largest first, with [param item] among it. Leaves the bag as it was
## and returns false if they do not all fit.
func _repack_with(item: ItemInstance) -> bool:
	var before: Dictionary = bag.snapshot()
	var everything: Array[ItemInstance] = bag.items()
	everything.append(item)
	if _take_out(bag.items()) and _put_in(everything):
		return true
	bag.restore(before)
	return false


func _to_free_hotbar_slot(item: ItemInstance) -> bool:
	if not item.data is ConsumableData:
		return false
	for slot: Equipment.Slot in Hotbar.SLOTS:
		if equipment.get_item(slot) == null:
			equipment.put(slot, item)
			return true
	return false


## Uses up one of what is in a consumable slot.
func use_up(slot: Equipment.Slot) -> void:
	use_one(equipment.get_item(slot))


## Takes one of an owned item, in the bag or worn, e.g. a jelly that was eaten.
func use_one(item: ItemInstance) -> void:
	var worn_before: Dictionary[Equipment.Slot, ItemInstance] = equipment.snapshot()
	item.count -= 1
	if item.count <= 0:
		bag.remove(item)
		equipment.remove(item)
	_announce(worn_before)


## Wears a new item at once. What it replaces goes into the bag, or is dropped if the bag is full.
## Returns false and changes nothing if it cannot be worn.
func wear_from_ground(item: ItemInstance) -> bool:
	if not item.data.allows_class(character_class):
		message.emit("Only for %s" % item.data.class_names())
		return false
	var worn_before: Dictionary[Equipment.Slot, ItemInstance] = equipment.snapshot()
	_stack(item)
	if item.count <= 0:
		changed.emit()
		return true
	var slot: Equipment.Slot = equipment.best_slot(item.data, character_class) as Equipment.Slot
	var homeless: Array[ItemInstance] = []
	for other: ItemInstance in equipment.displaced_by(item.data, slot):
		equipment.remove(other)
		if not bag.add(other):
			homeless.append(other)
	equipment.put(slot, item)
	_announce(worn_before)
	for other: ItemInstance in homeless:
		dropped.emit(other)
	return true


## Removes everything without dropping it.
func clear() -> void:
	var worn_before: Dictionary[Equipment.Slot, ItemInstance] = equipment.snapshot()
	bag = InventoryGrid.new(bag_size)
	equipment = Equipment.new()
	_announce(worn_before)


## Puts a new item straight into a slot. Returns false if it is not allowed there.
func wear_new(item: ItemInstance, slot: Equipment.Slot) -> bool:
	if equipment.twin_slot(item.data, slot, item) >= 0:
		return false
	return bag.add(item) and apply(InventoryCommand.to_slot(item, slot))


## Gives a saved character its items back, into an empty inventory: worn ones into their slots, the
## rest at their cells. What no longer fits there goes anywhere into the bag, else it is dropped.
func restore(worn: Dictionary[Equipment.Slot, ItemInstance], in_bag: Dictionary[ItemInstance, Vector2i]) -> void:
	for slot: Equipment.Slot in worn:
		# An item that cannot be worn stays in the bag.
		if not wear_new(worn[slot], slot) and bag.find(worn[slot].uid) == null:
			dropped.emit(worn[slot])
	for item: ItemInstance in in_bag:
		if not bag.place(item, in_bag[item]) and not bag.add(item):
			dropped.emit(item)
	changed.emit()


## Returns the owned item with this id, or null.
func find(uid: int) -> ItemInstance:
	var item: ItemInstance = bag.find(uid)
	return item if item != null else equipment.find(uid)


## Returns true if [method apply] would succeed. Changes nothing.
func can_apply(command: InventoryCommand) -> bool:
	var state: State = _save()
	var is_possible: bool = _try(command)
	_restore(state)
	return is_possible


## Performs a command. Returns false and changes nothing if it is not allowed.
func apply(command: InventoryCommand) -> bool:
	var state: State = _save()
	var item: ItemInstance = find(command.uid)
	if not _try(command):
		_restore(state)
		if not _reason.is_empty():
			message.emit(_reason)
		return false
	_announce(state.worn)
	if command.type == InventoryCommand.Type.DROP:
		dropped.emit(item)
	return true


## Lets two bags exchange items. Returns false and changes nothing if an item is missing or does not
## fit.
static func swap(first: Inventory, from_first: Array[ItemInstance], second: Inventory, from_second: Array[ItemInstance]) -> bool:
	var first_state: Dictionary = first.bag.snapshot()
	var second_state: Dictionary = second.bag.snapshot()
	var is_possible: bool = first != second and first._take_out(from_first) and second._take_out(from_second)
	if is_possible and first._put_in(from_second) and second._put_in(from_first):
		first.changed.emit()
		second.changed.emit()
		return true
	first.bag.restore(first_state)
	second.bag.restore(second_state)
	return false


## Returns the sum of all bonuses of equipped items and sets.
func total_bonuses() -> StatBonuses:
	var total: StatBonuses = StatBonuses.new()
	for item: ItemInstance in equipment.items():
		var bonuses: StatBonuses = item.bonuses()
		if bonuses != null:
			total.add(bonuses)
	for item_set: ItemSet in ItemSetRegistry.all():
		var worn: Dictionary[StringName, ItemInstance] = worn_pieces(item_set)
		if not worn.is_empty():
			total.add(item_set.bonuses_for(worn.size(), set_quality(item_set)))
	return total


## Returns the worn pieces of a set by their ids. Of several copies of a piece, the best counts.
func worn_pieces(item_set: ItemSet) -> Dictionary[StringName, ItemInstance]:
	var worn: Dictionary[StringName, ItemInstance] = {}
	for item: ItemInstance in equipment.items():
		var id: StringName = item.data.id
		if id in item_set.pieces and (not worn.has(id) or worn[id].quality.rank < item.quality.rank):
			worn[id] = item
	return worn


## Returns the tier of a set's bonuses: that of the lowest worn piece.
func set_quality(item_set: ItemSet) -> ItemQuality:
	var lowest: ItemQuality = null
	for item: ItemInstance in worn_pieces(item_set).values():
		if lowest == null or item.quality.rank < lowest.rank:
			lowest = item.quality
	return lowest if lowest != null else ItemQuality.lowest()


## Returns the first set that is worn completely, or null.
func complete_set() -> ItemSet:
	for item_set: ItemSet in ItemSetRegistry.all():
		if worn_pieces(item_set).size() >= item_set.pieces.size():
			return item_set
	return null


## Returns what would be taken off for an item, whoever owns it. Empty if it cannot be worn.
func replaced_by(item: ItemInstance) -> Array[ItemInstance]:
	var slot: int = equipment.best_slot(item.data, character_class)
	return equipment.displaced_by(item.data, slot as Equipment.Slot) if slot >= 0 else ([] as Array[ItemInstance])


## Returns what wearing an item would do, whoever owns it, or null if it cannot be worn. Changes
## nothing.
func preview_wearing(item: ItemInstance) -> Preview:
	var slot: int = equipment.best_slot(item.data, character_class)
	if slot < 0 or equipment.slot_of(item) >= 0:
		return null
	var worn_state: Dictionary[Equipment.Slot, ItemInstance] = equipment.snapshot()
	for other: ItemInstance in replaced_by(item):
		equipment.remove(other)
	equipment.put(slot as Equipment.Slot, item)
	var preview: Preview = Preview.new()
	preview.bonuses = total_bonuses()
	preview.complete_set = complete_set()
	equipment.restore(worn_state)
	return preview


func _save() -> State:
	var state: State = State.new()
	state.bag = bag.snapshot()
	state.worn = equipment.snapshot()
	for item: ItemInstance in bag.items() + equipment.items():
		state.counts[item] = item.count
	return state


func _restore(state: State) -> void:
	bag.restore(state.bag)
	equipment.restore(state.worn)
	for item: ItemInstance in state.counts:
		item.count = state.counts[item]


## Moves as much as possible of an item onto equal ones, first in the consumable slots.
func _stack(item: ItemInstance) -> void:
	for other: ItemInstance in equipment.items() + bag.items():
		if item.count > 0 and other.stacks_with(item):
			other.take_from(item)


func _take_out(items: Array[ItemInstance]) -> bool:
	for item: ItemInstance in items:
		if not bag.remove(item):
			return false
	return true


## Large items first, they are the hardest to fit.
func _put_in(items: Array[ItemInstance]) -> bool:
	var sorted: Array[ItemInstance] = items.duplicate()
	sorted.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.data.grid_size.x * a.data.grid_size.y > b.data.grid_size.x * b.data.grid_size.y)
	for item: ItemInstance in sorted:
		if not bag.add(item):
			return false
	return true


func _announce(worn_before: Dictionary[Equipment.Slot, ItemInstance]) -> void:
	for slot: Equipment.Slot in Equipment.KIND_OF:
		var item: ItemInstance = equipment.get_item(slot)
		if worn_before.get(slot) != item:
			equipment_changed.emit(slot, item)
	changed.emit()


## Performs a command without undoing anything on failure.
func _try(command: InventoryCommand) -> bool:
	_reason = ""
	var item: ItemInstance = find(command.uid)
	# Using is the hotbar's work; here it would only take the item away. Tomes are gone.
	if item == null or command.type in [InventoryCommand.Type.USE, InventoryCommand.Type.INSCRIBE]:
		return false
	var from_cell: Vector2i = bag.cell_of(item)
	var from_slot: int = equipment.slot_of(item)
	bag.remove(item)
	equipment.remove(item)
	match command.type:
		InventoryCommand.Type.MOVE_TO_BAG:
			return _try_bag(item, command.cell, from_cell, from_slot)
		InventoryCommand.Type.MOVE_TO_SLOT:
			return _try_slot(item, command.slot, from_cell, from_slot)
	return true


func _try_bag(item: ItemInstance, cell: Vector2i, from_cell: Vector2i, from_slot: int) -> bool:
	if cell == InventoryGrid.NO_CELL:
		return bag.add(item) or _fail("Bag is full")
	if not bag.is_inside(item.data.grid_size, cell):
		return false
	var others: Array[ItemInstance] = bag.overlapping(item.data.grid_size, cell)
	# One item in the way is swapped, more are not.
	if others.size() > 1:
		return false
	if others.size() == 1 and others[0].stacks_with(item):
		return _put_on(others[0], item, from_cell, from_slot)
	for other: ItemInstance in others:
		bag.remove(other)
	if not bag.place(item, cell):
		return false
	for other: ItemInstance in others:
		if not _put_back(other, from_cell, from_slot):
			return _fail("No room to swap")
	return true


func _try_slot(item: ItemInstance, wanted_slot: int, from_cell: Vector2i, from_slot: int) -> bool:
	var slot: int = wanted_slot
	if slot == InventoryCommand.ANY_SLOT:
		slot = _slot_to_stack(item)
	if slot == InventoryCommand.ANY_SLOT:
		slot = equipment.best_slot(item.data, character_class)
	elif item.data is WeaponData and (item.data as WeaponData).is_two_handed() and slot == Equipment.Slot.WEAPON_LEFT:
		slot = Equipment.Slot.WEAPON_RIGHT
	if not item.data.allows_class(character_class):
		return _fail("Only for %s" % item.data.class_names())
	if slot < 0 or not equipment.accepts(slot as Equipment.Slot, item.data, character_class):
		return false
	if equipment.twin_slot(item.data, slot, item) >= 0:
		return _fail("Only one of each accessory")
	var there: ItemInstance = equipment.get_item(slot as Equipment.Slot)
	if there != null and there.stacks_with(item):
		return _put_on(there, item, from_cell, from_slot)
	var displaced: Array[ItemInstance] = equipment.displaced_by(item.data, slot as Equipment.Slot)
	for other: ItemInstance in displaced:
		equipment.remove(other)
	equipment.put(slot as Equipment.Slot, item)
	for other: ItemInstance in displaced:
		if not _put_back(other, from_cell, from_slot):
			return _fail("Bag is full")
	return true


## Puts an item on top of an equal one. What is too much goes back.
func _put_on(target: ItemInstance, item: ItemInstance, from_cell: Vector2i, from_slot: int) -> bool:
	if target.count >= target.stack_limit():
		return false
	target.take_from(item)
	return item.count <= 0 or _put_back(item, from_cell, from_slot)


## Returns the consumable slot with equal items and some room, or [constant InventoryCommand.ANY_SLOT].
func _slot_to_stack(item: ItemInstance) -> int:
	for slot: Equipment.Slot in Hotbar.SLOTS:
		var other: ItemInstance = equipment.get_item(slot)
		if other != null and other.stacks_with(item) and other.count < other.stack_limit():
			return slot
	return InventoryCommand.ANY_SLOT


## Finds a place for an item that had to move: where the other one came from, else the bag.
func _put_back(item: ItemInstance, cell: Vector2i, slot: int) -> bool:
	if slot >= 0 and equipment.accepts(slot as Equipment.Slot, item.data, character_class):
		if equipment.displaced_by(item.data, slot as Equipment.Slot).is_empty():
			equipment.put(slot as Equipment.Slot, item)
			return true
	if cell != InventoryGrid.NO_CELL and bag.place(item, cell):
		return true
	return bag.add(item)


func _fail(reason: String) -> bool:
	_reason = reason
	return false

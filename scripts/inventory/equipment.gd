class_name Equipment
extends RefCounted
## What a character wears and holds, and which slot takes what.

enum Slot {
	ACCESSORY_1, ACCESSORY_2, ACCESSORY_3, HAT, ARMOR, WEAPON_RIGHT, WEAPON_LEFT, SPECIAL, HANDS,
	CONSUMABLE_1, CONSUMABLE_2, CONSUMABLE_3, CONSUMABLE_4, CONSUMABLE_5, PET,
	# Appended: saves and commands carry slot numbers.
	CONSUMABLE_6, CONSUMABLE_7, CONSUMABLE_8, CONSUMABLE_9,
}

const KIND_OF: Dictionary[Slot, ItemData.Kind] = {
	Slot.ACCESSORY_1: ItemData.Kind.ACCESSORY,
	Slot.ACCESSORY_2: ItemData.Kind.ACCESSORY,
	Slot.ACCESSORY_3: ItemData.Kind.ACCESSORY,
	Slot.HAT: ItemData.Kind.HAT,
	Slot.ARMOR: ItemData.Kind.ARMOR,
	Slot.WEAPON_RIGHT: ItemData.Kind.WEAPON,
	Slot.WEAPON_LEFT: ItemData.Kind.WEAPON,
	Slot.SPECIAL: ItemData.Kind.SPECIAL,
	Slot.HANDS: ItemData.Kind.HANDS,
	Slot.CONSUMABLE_1: ItemData.Kind.CONSUMABLE,
	Slot.CONSUMABLE_2: ItemData.Kind.CONSUMABLE,
	Slot.CONSUMABLE_3: ItemData.Kind.CONSUMABLE,
	Slot.CONSUMABLE_4: ItemData.Kind.CONSUMABLE,
	Slot.CONSUMABLE_5: ItemData.Kind.CONSUMABLE,
	Slot.PET: ItemData.Kind.PET,
	Slot.CONSUMABLE_6: ItemData.Kind.CONSUMABLE,
	Slot.CONSUMABLE_7: ItemData.Kind.CONSUMABLE,
	Slot.CONSUMABLE_8: ItemData.Kind.CONSUMABLE,
	Slot.CONSUMABLE_9: ItemData.Kind.CONSUMABLE,
}

var _items: Dictionary[Slot, ItemInstance] = {}


## Returns the item in a slot, or null.
func get_item(slot: Slot) -> ItemInstance:
	return _items.get(slot)


## Returns the weapon in a weapon slot, or null.
func get_weapon(slot: Slot) -> WeaponData:
	var item: ItemInstance = get_item(slot)
	return item.data as WeaponData if item != null else null


## Returns all equipped items.
func items() -> Array[ItemInstance]:
	return _items.values()


## Returns the slot an item is in, or -1.
func slot_of(item: ItemInstance) -> int:
	for slot: Slot in _items:
		if _items[slot] == item:
			return slot
	return -1


## Returns the item with this id, or null.
func find(uid: int) -> ItemInstance:
	for item: ItemInstance in _items.values():
		if item.uid == uid:
			return item
	return null


## Returns true if the right hand holds a two-handed weapon.
func is_two_handed() -> bool:
	var weapon: WeaponData = get_weapon(Slot.WEAPON_RIGHT)
	return weapon != null and weapon.is_two_handed()


## Returns true if the slot takes this kind of item and the class may use it. Does not look at
## what is equipped already.
func accepts(slot: Slot, data: ItemData, character_class: StringName) -> bool:
	if KIND_OF[slot] != data.kind or not data.allows_class(character_class):
		return false
	return slot == Slot.WEAPON_RIGHT or not (data is WeaponData) or not (data as WeaponData).is_two_handed()


## Returns what must be taken off before the item can go into the slot.
func displaced_by(data: ItemData, slot: Slot) -> Array[ItemInstance]:
	var result: Array[ItemInstance] = []
	if _items.has(slot):
		result.append(_items[slot])
	if data is WeaponData:
		if (data as WeaponData).is_two_handed():
			_append_if_present(result, Slot.WEAPON_RIGHT)
			_append_if_present(result, Slot.WEAPON_LEFT)
		elif is_two_handed():
			_append_if_present(result, Slot.WEAPON_RIGHT)
	return result


## Returns the accessory slot other than [param slot] that holds another copy of [param data] (not
## [param moving]), or -1. Always -1 for other kinds: only accessories are worn once each.
func twin_slot(data: ItemData, slot: int = -1, moving: ItemInstance = null) -> int:
	if data.kind != ItemData.Kind.ACCESSORY:
		return -1
	for other: Slot in [Slot.ACCESSORY_1, Slot.ACCESSORY_2, Slot.ACCESSORY_3]:
		var worn: ItemInstance = get_item(other)
		if other != slot and worn != null and worn != moving and worn.data.id == data.id:
			return other
	return -1


## Returns the best slot for an item: a free one if possible, else the one whose item should be
## replaced; for an accessory worn already, the slot of that copy. -1 if none takes it.
func best_slot(data: ItemData, character_class: StringName) -> int:
	var twin: int = twin_slot(data)
	if twin >= 0:
		return twin if accepts(twin as Slot, data, character_class) else -1
	var candidates: Array[Slot] = []
	for slot: Slot in KIND_OF:
		if accepts(slot, data, character_class):
			candidates.append(slot)
	if _is_shield(data):
		# Shields belong into the left hand.
		candidates.reverse()
	for slot: Slot in candidates:
		if displaced_by(data, slot).is_empty():
			return slot
	return _slot_to_replace(data, candidates)


## Weapons replace shields with shields and others with others. Otherwise the item with the
## lowest tier goes, then the first one.
func _slot_to_replace(data: ItemData, candidates: Array[Slot]) -> int:
	var best: int = -1
	for slot: Slot in candidates:
		if best < 0 or _is_better_to_replace(data, slot, best as Slot):
			best = slot
	return best


func _is_better_to_replace(data: ItemData, slot: Slot, than: Slot) -> bool:
	var item: ItemInstance = get_item(slot)
	var other: ItemInstance = get_item(than)
	if item == null or other == null:
		return false
	if data is WeaponData:
		return _is_shield(item.data) == _is_shield(data) and _is_shield(other.data) != _is_shield(data)
	return item.quality.rank < other.quality.rank


static func _is_shield(data: ItemData) -> bool:
	return data is WeaponData and (data as WeaponData).style == WeaponData.Style.SHIELD


## Puts an item into an empty slot.
func put(slot: Slot, item: ItemInstance) -> void:
	_items[slot] = item


## Takes an item off. Returns false if it was not equipped.
func remove(item: ItemInstance) -> bool:
	var slot: int = slot_of(item)
	return slot >= 0 and _items.erase(slot)


## Returns the contents, for [method restore] and comparisons.
func snapshot() -> Dictionary[Slot, ItemInstance]:
	return _items.duplicate()


## Goes back to a [method snapshot].
func restore(state: Dictionary[Slot, ItemInstance]) -> void:
	_items = state.duplicate()


func _append_if_present(result: Array[ItemInstance], slot: Slot) -> void:
	if _items.has(slot) and _items[slot] not in result:
		result.append(_items[slot])

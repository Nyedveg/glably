class_name StartingItem
extends Resource
## An item a class begins with, and the slot it is worn in.

@export var item: ItemData
@export var slot: Equipment.Slot = Equipment.Slot.WEAPON_RIGHT
## Lies in the bag instead.
@export var in_bag: bool = false

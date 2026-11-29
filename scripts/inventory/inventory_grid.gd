class_name InventoryGrid
extends RefCounted
## Bag of cells. Items take up a rectangle of cells and cannot be rotated.

const NO_CELL: Vector2i = Vector2i(-1, -1)

var size: Vector2i

## Item id -> top left cell, and item id -> item.
var _cells: Dictionary[int, Vector2i] = {}
var _items: Dictionary[int, ItemInstance] = {}


func _init(grid_size: Vector2i) -> void:
	size = grid_size


## Returns all items in the bag.
func items() -> Array[ItemInstance]:
	return _items.values()


## Returns the item with this id, or null.
func find(uid: int) -> ItemInstance:
	return _items.get(uid)


## Returns the top left cell of an item, or [constant NO_CELL].
func cell_of(item: ItemInstance) -> Vector2i:
	return _cells.get(item.uid, NO_CELL)


## Returns the item covering a cell, or null.
func item_at(cell: Vector2i) -> ItemInstance:
	for uid: int in _cells:
		if Rect2i(_cells[uid], _items[uid].data.grid_size).has_point(cell):
			return _items[uid]
	return null


## Returns true if an area of cells lies inside the bag.
func is_inside(area_size: Vector2i, cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).encloses(Rect2i(cell, area_size))


## Returns every item that overlaps an area of cells.
func overlapping(area_size: Vector2i, cell: Vector2i) -> Array[ItemInstance]:
	var area: Rect2i = Rect2i(cell, area_size)
	var result: Array[ItemInstance] = []
	for uid: int in _cells:
		if Rect2i(_cells[uid], _items[uid].data.grid_size).intersects(area):
			result.append(_items[uid])
	return result


## Returns true if the item fits at the cell.
func can_place(item: ItemInstance, cell: Vector2i) -> bool:
	return is_inside(item.data.grid_size, cell) and overlapping(item.data.grid_size, cell).is_empty()


## Puts an item at a cell. Returns false if it does not fit or is already in the bag.
func place(item: ItemInstance, cell: Vector2i) -> bool:
	if _items.has(item.uid) or not can_place(item, cell):
		return false
	_cells[item.uid] = cell
	_items[item.uid] = item
	return true


## Returns the first cell the item fits at, row by row, or [constant NO_CELL].
func find_space(item: ItemInstance) -> Vector2i:
	for y: int in size.y:
		for x: int in size.x:
			if can_place(item, Vector2i(x, y)):
				return Vector2i(x, y)
	return NO_CELL


## Puts an item wherever it fits. Returns false if it does not.
func add(item: ItemInstance) -> bool:
	var cell: Vector2i = find_space(item)
	return cell != NO_CELL and place(item, cell)


## Takes an item out. Returns false if it is not in the bag.
func remove(item: ItemInstance) -> bool:
	_cells.erase(item.uid)
	return _items.erase(item.uid)


## Returns the contents, for [method restore].
func snapshot() -> Dictionary:
	return {"cells": _cells.duplicate(), "items": _items.duplicate()}


## Goes back to a [method snapshot].
func restore(state: Dictionary) -> void:
	_cells.assign(state["cells"])
	_items.assign(state["items"])

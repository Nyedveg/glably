class_name ItemSetRegistry
extends RefCounted
## All item sets. A new set is one file here.

const PATHS: Array[String] = [
	"res://resources/sets/rain.tres",
	"res://resources/sets/trophy.tres",
]

static var _all: Array[ItemSet] = []


## Returns every set.
static func all() -> Array[ItemSet]:
	if _all.is_empty():
		for path: String in PATHS:
			_all.append(load(path) as ItemSet)
	return _all


## Returns the set an item belongs to, or null.
static func find_for(item_id: StringName) -> ItemSet:
	for item_set: ItemSet in all():
		if item_id in item_set.pieces:
			return item_set
	return null

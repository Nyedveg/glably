class_name ClassRegistry
extends RefCounted
## All playable classes, by id.

const PATHS: Dictionary[StringName, String] = {
	&"wizard": "res://resources/classes/wizard.tres",
	&"rogue": "res://resources/classes/rogue.tres",
	&"knight": "res://resources/classes/knight.tres",
	&"brute": "res://resources/classes/brute.tres",
	&"marksman": "res://resources/classes/marksman.tres",
}


## Returns a class, or null if the id is unknown.
static func find(id: StringName) -> CharacterClass:
	return load(PATHS[id]) as CharacterClass if PATHS.has(id) else null


## Returns every class, in the order of the selection screen.
static func all() -> Array[CharacterClass]:
	var result: Array[CharacterClass] = []
	for id: StringName in PATHS:
		result.append(find(id))
	return result

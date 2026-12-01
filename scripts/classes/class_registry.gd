class_name ClassRegistry
extends RefCounted
## All playable classes, by id.

const PATHS: Dictionary[StringName, String] = {
	&"caster": "res://resources/classes/caster.tres",
	&"assassin": "res://resources/classes/assassin.tres",
	&"tank": "res://resources/classes/tank.tres",
	&"ranger": "res://resources/classes/ranger.tres",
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

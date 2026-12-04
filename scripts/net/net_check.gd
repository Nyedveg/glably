class_name NetCheck
extends RefCounted
## Small helpers for messages between machines: whether arguments are what they should be, and files of the
## game told by their names.

const ATTACKS: String = "res://resources/attacks/"
const STATUSES: String = "res://resources/statuses/"
const SHOTS: String = "res://resources/projectiles/"
const SPELLS: String = "res://resources/spells/"
const SOUNDS: String = "res://resources/sounds/"
const ENEMIES: String = "res://scenes/enemies/"
const FAMILIARS: String = "res://scenes/familiars/"


## Returns true if the arguments are of these types, and finite.
static func fits(args: Array, types: Array[int]) -> bool:
	if args.size() != types.size():
		return false
	for i: int in types.size():
		if typeof(args[i]) != types[i]:
			return false
		if (args[i] is float and not is_finite(args[i] as float)) or (args[i] is Vector3 and not (args[i] as Vector3).is_finite()):
			return false
		if args[i] is Vector2 and not (args[i] as Vector2).is_finite():
			return false
	return true


## A whole number as it was told, or 0 for anything else.
static func whole(value: Variant) -> int:
	return value if value is int else 0


## A resource of a folder as it is told: the name of its file. Empty for none, and for one that is in no file
## there.
static func name_of(resource: Resource, folder: String) -> String:
	return name_in(resource.resource_path, folder) if resource != null else ""


## The same for a path.
static func name_in(path: String, folder: String) -> String:
	return path.get_file().get_basename() if path.begins_with(folder) else ""


## Returns the resource of a folder with a name, or null.
static func resource_of(folder: String, file: String) -> Resource:
	var path: String = folder + file + ".tres"
	return load(path) if file.is_valid_ascii_identifier() and ResourceLoader.exists(path) else null


## Returns a new enemy or familiar of a scene of the game, or null.
static func enemy_of(path: String) -> Node:
	var is_one: bool = path.ends_with(".tscn") and not path.contains("..") and (path.begins_with(ENEMIES) or path.begins_with(FAMILIARS))
	var made: Node = (load(path) as PackedScene).instantiate() if is_one and ResourceLoader.exists(path) else null
	if made != null and not made is CharacterBody3D:
		made.free()
		return null
	return made


## Returns a new portal or chest of a scene of the game, or null.
static func interactable_of(path: String) -> Interactable:
	var is_one: bool = path.begins_with("res://scenes/") and path.ends_with(".tscn") and not path.contains("..") and ResourceLoader.exists(path)
	var made: Node = (load(path) as PackedScene).instantiate() if is_one else null
	if made is TeleportDoor or made is LootChest:
		return made as Interactable
	if made != null:
		made.free()
	return null

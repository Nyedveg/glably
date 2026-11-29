class_name SaveSlots
extends RefCounted
## The file with the characters of this machine: [constant COUNT] slots, each a character as
## [method CharacterSave.dict_of] wrote it, or null for an empty one; and the graveyard, the last
## [constant GRAVES] characters that were gone for good, newest first. Not simulation; a server will
## keep characters itself.

const PATH: String = "user://characters.json"
const COUNT: int = 3
const GRAVES: int = 10


## Returns what is in each slot: [constant COUNT] entries, each a Dictionary or null.
static func read(path: String) -> Array:
	return _load(path)["slots"]


## Returns the characters in the graveyard, newest first, each a Dictionary.
static func graveyard(path: String) -> Array:
	return _load(path)["graveyard"]


## Puts a character into a slot, or empties it with null. The others stay as they are, even if they
## cannot be read, and so does the graveyard. Returns false if the file could not be written.
static func write(path: String, index: int, data: Variant) -> bool:
	var contents: Dictionary = _load(path)
	(contents["slots"] as Array)[index] = data
	return _store(path, contents)


## Puts a character that is gone for good into the graveyard, as the newest. The oldest goes when it
## is full. Returns false if the file could not be written.
static func bury(path: String, data: Dictionary) -> bool:
	var contents: Dictionary = _load(path)
	var graves: Array = contents["graveyard"]
	graves.push_front(data)
	graves.resize(mini(graves.size(), GRAVES))
	return _store(path, contents)


## Everything in the file: its slots and its graveyard. A file that cannot be read is moved aside to
## ".broken", so that the next write does not lose it.
static func _load(path: String) -> Dictionary:
	var slots: Array = []
	slots.resize(COUNT)
	var contents: Dictionary = {"slots": slots, "graveyard": []}
	# A write that was cut off between taking the old file away and putting the new one there.
	var source: String = path if FileAccess.file_exists(path) else path + ".tmp"
	if not FileAccess.file_exists(source):
		return contents
	var json: JSON = JSON.new()
	var is_parsed: bool = json.parse(FileAccess.get_file_as_string(source)) == OK
	var data: Dictionary = json.data as Dictionary if is_parsed and json.data is Dictionary else {}
	var stored: Variant = data.get("slots")
	if not stored is Array:
		DirAccess.rename_absolute(source, path + ".broken")
		return contents
	for i: int in mini((stored as Array).size(), COUNT):
		slots[i] = (stored as Array)[i] if (stored as Array)[i] is Dictionary else null
	var graves: Variant = data.get("graveyard")
	if graves is Array:
		for entry: Variant in graves as Array:
			if entry is Dictionary and (contents["graveyard"] as Array).size() < GRAVES:
				(contents["graveyard"] as Array).append(entry)
	return contents


## Written in full before it replaces the old file, so a crash never leaves half a file.
static func _store(path: String, contents: Dictionary) -> bool:
	var temporary: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(contents, "\t"))
	file.close()
	return DirAccess.rename_absolute(temporary, path) == OK

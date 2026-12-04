class_name SaveSlots
extends RefCounted
## The file with the characters of this machine: [constant COUNT] slots, each a character as
## [method CharacterSave.dict_of] wrote it, or null for an empty one; the graveyard, the last
## [constant GRAVES] characters that were gone for good, newest first; and the vault's shared chests, which
## every character here reaches. Kept in one file, so that an item moved between a character and a shared
## chest is written in one go: never in both, never in neither. Not simulation; a server will keep characters
## itself.

const PATH: String = "user://characters.json"
const COUNT: int = 3
const GRAVES: int = 10


## Returns what is in each slot: [constant COUNT] entries, each a Dictionary or null.
static func read(path: String) -> Array:
	return _load(path)["slots"]


## Returns the characters in the graveyard, newest first, each a Dictionary.
static func graveyard(path: String) -> Array:
	return _load(path)["graveyard"]


## Returns the vault's shared chests as [method CharacterSave.grid_list] wrote them, one list each.
static func shared_vault(path: String) -> Array:
	return _load(path)["vault"]


## Puts a character into a slot, or empties it with null, and with [param shared] (lists as
## [method shared_vault] gives them) the shared chests too. The others stay as they are, even if they
## cannot be read, and so does the graveyard. Returns false if the file could not be written.
static func write(path: String, index: int, data: Variant, shared: Variant = null) -> bool:
	var contents: Dictionary = _load(path)
	(contents["slots"] as Array)[index] = data
	if shared is Array:
		contents["vault"] = shared
	return _store(path, contents)


## Puts a character that is gone for good into the graveyard, as the newest, without its chests: they
## are gone with it. The oldest goes when it is full. Returns false if the file could not be written.
static func bury(path: String, data: Dictionary) -> bool:
	var contents: Dictionary = _load(path)
	var graves: Array = contents["graveyard"]
	var buried: Dictionary = data.duplicate()
	buried.erase("vault")
	graves.push_front(buried)
	graves.resize(mini(graves.size(), GRAVES))
	return _store(path, contents)


## Everything in the file: its slots, its graveyard and the shared chests. A file that cannot be read is
## moved aside to ".broken", so that the next write does not lose it.
static func _load(path: String) -> Dictionary:
	var slots: Array = []
	slots.resize(COUNT)
	var contents: Dictionary = {"slots": slots, "graveyard": [], "vault": []}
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
	if data.get("vault") is Array:
		contents["vault"] = data["vault"]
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

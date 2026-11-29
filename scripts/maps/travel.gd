class_name Travel
extends RefCounted
## Going from one map to another through a door, with the same character: it is saved into its slot,
## the next map is loaded, and that map's [GameShell] plays the slot again where travellers arrive.
## Not part of the simulation: a server would move the player between its worlds itself.

## The slot of the character on its way, or -1.
static var slot: int = -1
## The file its slot is in, so that the next map reads the same one (tests use their own). Empty
## until someone travels.
static var save_path: String = ""
## Tests set this: [method go] then only writes down where it would go.
static var dry_run: bool = false
## Where the last [method go] went, or would have gone.
static var last_destination: String = ""


## Saves the character being played and loads [param scene_path], where it goes on.
static func go(tree: SceneTree, slots: CharacterSlots, scene_path: String) -> void:
	last_destination = scene_path
	if dry_run:
		return
	slots.save_current()
	slot = slots.active
	save_path = slots.save_path
	# Sounds still playing, like the wind, would not be freed otherwise.
	await ChipSound.stop_all(tree)
	tree.change_scene_to_file(scene_path)


## Returns the slot on its way and forgets it, or -1.
static func take_slot() -> int:
	var arriving: int = slot
	slot = -1
	return arriving

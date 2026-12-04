class_name CharacterSlots
extends CanvasLayer
## The characters of this machine, after Play on the title screen: [constant SaveSlots.COUNT] slots.
## A full one is played, an empty one makes a new character through the class selection, Delete
## (asked twice) empties one. Escape goes back to the title.
##
## Keeps the character being played saved: every [member autosave_interval], on the way to the main
## menu, and when it leaves (another slot, quitting); the vault's shared chests in the same write, read
## from the file whenever a character starts here. A character that is gone for good empties its
## slot, goes into the graveyard and brings up the game over screen; leaving while down counts as
## gone too. Going to the main menu while down does not, since the character stays in the world and
## may still be revived.
##
## In a map with pedestals (the estate) the slots are chosen there: the view looks at them, each shows
## its character (the one being played too: the view leaves the player itself out), the cards stand below,
## and the character chosen starts on its pedestal: the camera glides from there into its place behind it,
## and then the player gets the controls. Using a pedestal opens them again; Escape then goes back to playing.

## A character is being played now, and the player has the controls.
signal playing

@export var player: Player
@export var camera: FollowCamera
@export var class_select: ClassSelect
@export var start_menu: StartMenu
## Shown when the character is gone for good. Without one the slots open.
@export var game_over: GameOverScreen
## Tests use a file of their own.
@export var save_path: String = SaveSlots.PATH
## The lobby: a character chosen or made in a map without pedestals (after it perished in a dungeon,
## or from the main menu there) goes there next. Empty to stay (tests).
@export_file("*.tscn") var home_map: String = ""
## Seconds between saves while playing.
@export var autosave_interval: float = 30.0

## Seconds the camera takes from the pedestals to the character.
@export var glide_time: float = 1.4

## Not shown while choosing from the pedestals and until the camera is there (the HUD, the minimap).
@export var hidden_layers: Array[CanvasLayer] = []

## Set by the [GameShell] of maps that have them: the view of the pedestals, and one per slot.
var selection_view: Camera3D
var pedestals: Array[Pedestal] = []

## The slot of the character being played, or -1.
var active: int = -1
## What each slot holds, null for an empty one or one that cannot be read.
var saves: Array[CharacterSave] = []

var _unreadable: Array[bool] = []
## The slot a new character is being made for, or -1.
var _creating: int = -1
var _save_pending: bool = false
## Set when a character was chosen or made here but should go on in [member home_map].
var _going_home: bool = false
var _since_save: float = 0.0
## Opened from the game (a pedestal): Escape goes back to playing instead of to the title.
var _keeps_playing: bool = false
## The character being played as it was just before it was gone for good.
var _remains: Dictionary = {}
## The shared chests the player holds came from this file, so they may be written back.
var _shared_read: bool = false

@onready var _cards: SlotCards = $Cards


func _ready() -> void:
	visible = false
	# Closing the window quits through [method quit], which saves and lets the sounds go first.
	get_tree().auto_accept_quit = false
	# Saves a new character after the player's tick has made it.
	process_physics_priority = 1
	_cards.chosen.connect(choose)
	_cards.delete_pressed.connect(delete)
	if class_select != null:
		class_select.picked.connect(_on_class_picked)
		class_select.cancelled.connect(_on_class_cancelled)
	if camera != null:
		camera.arrived.connect(_start_playing)
	if player != null:
		player.perishing.connect(func() -> void: _remains = CharacterSave.dict_of(player))
		player.perished.connect(_on_perished)


## Shows the slots as they are on disk, with the character being played saved first. With
## [param keeps_playing] (from a pedestal) Escape goes back to the character being played.
func open(keeps_playing: bool = false) -> void:
	_keeps_playing = keeps_playing and active >= 0
	save_current()
	_cards.in_world = _has_pedestals()
	visible = true
	_refresh()
	_cards.deleting = -1
	ClassSelect.set_controls(player, camera, false)
	if _has_pedestals():
		# The character being played stands on its pedestal here, not where it was left.
		selection_view.cull_mask &= ~VisualLayers.CHARACTER
		selection_view.make_current()
		for hidden: CanvasLayer in hidden_layers:
			hidden.visible = false


## Goes on playing the character of a slot that came through a door, without the title screen.
func arrive(index: int) -> void:
	_refresh()
	if index < 0 or index >= saves.size() or saves[index] == null:
		return
	player.queue_character(saves[index])
	active = index
	_read_shared()
	start_menu.visible = false
	_close()


## Plays a full slot, or makes a new character in an empty one. The character being played goes
## on.
func choose(index: int) -> void:
	if not visible or index < 0 or index >= saves.size():
		return
	_cards.deleting = -1
	if index == active:
		_close()
	elif saves[index] != null:
		_leave()
		_start_on_pedestal(index)
		player.queue_character(saves[index])
		_going_home = _should_go_home()
		active = index
		_read_shared()
		_close()
	elif not _unreadable[index]:
		_creating = index
		visible = false
		class_select.open()


## Empties a slot on the second press.
func delete(index: int) -> void:
	if not visible or not _cards.has_delete(index):
		return
	if _cards.deleting != index:
		_cards.deleting = index
		return
	# The shared chests are written only with the character that holds them: else an item could be in both.
	SaveSlots.write(save_path, index, null, _shared_lists() if index == active else null)
	if index == active:
		active = -1
	_refresh()
	_cards.deleting = -1


## Saves the character being played. While it is down the last save stays.
func save_current() -> void:
	_since_save = 0.0
	if active >= 0 and player != null and not player.is_downed():
		SaveSlots.write(save_path, active, CharacterSave.dict_of(player), _shared_lists())


## The shared chests as the file keeps them, or null if they were not read from it.
func _shared_lists() -> Variant:
	if not _shared_read:
		return null
	return player.inventory.shared.map(func(chest: InventoryGrid) -> Array: return CharacterSave.grid_list(chest))


## Takes the shared chests from the file, as every character here finds them.
func _read_shared() -> void:
	var lists: Array[Dictionary] = CharacterSave.chests_from(SaveSlots.shared_vault(save_path))
	var chests: Array[InventoryGrid] = player.inventory.new_chests()
	for i: int in mini(lists.size(), chests.size()):
		for item: ItemInstance in lists[i]:
			if not chests[i].place(item, lists[i][item]):
				chests[i].add(item)
	player.inventory.shared = chests
	_shared_read = true


## Saves and quits, once the sounds have stopped.
func quit() -> void:
	_leave()
	await ChipSound.stop_all(get_tree())
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()


func _process(delta: float) -> void:
	if visible and _has_pedestals():
		for i: int in pedestals.size():
			pedestals[i].set_lit(i == _cards.selected)
	_since_save += delta
	if _since_save >= autosave_interval:
		save_current()


func _physics_process(_delta: float) -> void:
	if _save_pending:
		_save_pending = false
		save_current()
	# A tick after the character was chosen or made, once the player plays it.
	if _going_home:
		_going_home = false
		Travel.go(get_tree(), self, home_map)


## No menu opens while the camera glides to the character.
func _input(event: InputEvent) -> void:
	if camera != null and camera.is_gliding() and not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key: InputEventKey = event as InputEventKey
	if event.is_action_pressed(&"ui_cancel") and _keeps_playing and active >= 0:
		_close()
	elif event.is_action_pressed(&"ui_cancel"):
		visible = false
		start_menu.open()
	elif event.is_action_pressed(&"ui_left"):
		_cards.selected = posmod(_cards.selected - 1, SaveSlots.COUNT)
	elif event.is_action_pressed(&"ui_right"):
		_cards.selected = posmod(_cards.selected + 1, SaveSlots.COUNT)
	# Space also counts as accept, but a stray jump must not choose.
	elif event.is_action_pressed(&"ui_accept") and (key == null or key.keycode != KEY_SPACE):
		choose(_cards.selected)
	elif key != null and key.pressed and not key.echo and key.keycode == KEY_DELETE:
		delete(_cards.selected)
	# Nothing below this screen reacts to buttons.
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


## Goes on to playing: from the pedestals the camera glides to the character first.
func _close() -> void:
	visible = false
	if not _has_pedestals() or camera == null:
		_start_playing()
		return
	for pedestal: Pedestal in pedestals:
		pedestal.set_lit(false)
	_show_statues()
	if selection_view.is_current():
		camera.glide_from(selection_view, glide_time)
	else:
		# Through a door: no view of the pedestals came before.
		camera.make_current()
		_start_playing()


func _start_playing() -> void:
	ClassSelect.set_controls(player, camera, true)
	for hidden: CanvasLayer in hidden_layers:
		hidden.visible = true
	playing.emit()


## Returns true if a character chosen here goes on in the lobby instead.
func _should_go_home() -> bool:
	return not home_map.is_empty() and not _has_pedestals()


func _has_pedestals() -> bool:
	return selection_view != null and pedestals.size() >= SaveSlots.COUNT


## The character of a slot starts on its pedestal, looking into the hall.
func _start_on_pedestal(index: int) -> void:
	if not _has_pedestals():
		return
	player.set_spawn(pedestals[index].spawn_transform())
	if camera != null:
		camera.yaw = pedestals[index].view_yaw
		camera.snap_to_target()


## The character being played leaves the world: saved, or gone if it is down.
func _leave() -> void:
	if active >= 0 and player.is_downed():
		SaveSlots.write(save_path, active, null, _shared_lists())
		SaveSlots.bury(save_path, CharacterSave.dict_of(player))
		active = -1
	save_current()


## Returns the characters in the graveyard that can be read, newest first.
func graveyard() -> Array[CharacterSave]:
	var dead: Array[CharacterSave] = []
	for data: Variant in SaveSlots.graveyard(save_path):
		var save: CharacterSave = CharacterSave.from_dict(data as Dictionary)
		if save != null:
			dead.append(save)
	return dead


func _refresh() -> void:
	saves.clear()
	_unreadable.clear()
	for data: Variant in SaveSlots.read(save_path):
		var save: CharacterSave = CharacterSave.from_dict(data as Dictionary) if data is Dictionary else null
		saves.append(save)
		_unreadable.append(data != null and save == null)
	_cards.show_slots(saves, _unreadable, active)
	_show_statues()


## Each pedestal shows its character; while the slots are closed the one being played walks around instead.
func _show_statues() -> void:
	if _has_pedestals():
		for i: int in pedestals.size():
			pedestals[i].show_save(saves[i] if i < saves.size() and (visible or i != active) else null)


func _on_class_picked(_id: StringName) -> void:
	if _creating >= 0:
		_leave()
		active = _creating
		_creating = -1
		_read_shared()
		_going_home = _should_go_home()
		if _has_pedestals():
			_start_on_pedestal(active)
			player.queue_respawn()
			# The class selection gave the controls back; they come when the camera is there.
			ClassSelect.set_controls(player, camera, false)
			_close()
	# Also after F5: the character in this slot is now a new one.
	_save_pending = active >= 0


func _on_class_cancelled() -> void:
	if _creating >= 0:
		_creating = -1
		open(_keeps_playing)


func _on_perished() -> void:
	_save_pending = false
	if active >= 0:
		SaveSlots.write(save_path, active, null, _shared_lists())
		SaveSlots.bury(save_path, _remains)
		active = -1
	if game_over != null:
		game_over.open(CharacterSave.from_dict(_remains))
	else:
		open()

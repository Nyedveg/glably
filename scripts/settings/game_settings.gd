class_name GameSettings
extends RefCounted
## What the player set in the menus: keys, sound and picture. Kept in a file, not part of the
## simulation. The values live here as static variables; [method apply] hands them on.

const PATH: String = "user://settings.cfg"
## Actions that can be bound to another key or mouse button, in the order of the menu.
const REBINDABLE: Array[StringName] = [
	InputActions.MOVE_UP, InputActions.MOVE_DOWN, InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT,
	InputActions.JUMP, InputActions.CROUCH, InputActions.CAST, InputActions.ATTACK, InputActions.ATTACK_ALT,
	InputActions.INTERACT, InputActions.EQUIP, InputActions.TRADE,
	&"use_1", &"use_2", &"use_3", &"use_4", &"use_5", &"use_6", &"use_7", &"use_8", &"use_9", &"inventory",
	&"emote", &"ping", &"chat",
]
const ACTION_NAMES: Dictionary[StringName, String] = {
	&"move_up": "Forward", &"move_down": "Back", &"move_left": "Left", &"move_right": "Right",
	&"jump": "Jump", &"crouch": "Crouch, slide", &"cast": "Cast (hold)", &"attack": "Attack",
	&"attack_alt": "Block, special, zoom", &"interact": "Pick up, revive", &"equip": "Equip from ground",
	&"trade": "Trade", &"use_1": "Hotbar 1", &"use_2": "Hotbar 2", &"use_3": "Hotbar 3", &"use_4": "Hotbar 4",
	&"use_5": "Hotbar 5", &"use_6": "Hotbar 6", &"use_7": "Hotbar 7", &"use_8": "Hotbar 8", &"use_9": "Hotbar 9",
	&"inventory": "Menu", &"emote": "Emote (hold)", &"ping": "Ping (friends)", &"chat": "Chat (friends)",
}
## Audio buses by setting; see default_bus_layout.tres.
const BUSES: Dictionary[StringName, String] = {&"master_volume": "Master", &"music_volume": "Music", &"effects_volume": "Effects"}
const FRAME_CAPS: Array[int] = [30, 60, 120, 0]
const SHADOW_SIZES: Array[int] = [512, 1024, 2048, 4096]

static var master_volume: float = 0.8
static var music_volume: float = 0.8
static var effects_volume: float = 0.8
static var fullscreen: bool = true
static var vsync: bool = true
## Index into [constant FRAME_CAPS]; the last is no limit.
static var frame_cap: int = 3
static var dither: bool = true
static var wobble: bool = true
## Index into [constant SHADOW_SIZES].
static var shadows: int = 1
## The file was read; maps after the first only apply what is set.
static var is_loaded: bool = false
## What friends see over the player's head.
static var player_name: String = NetSession.DEFAULT_NAME
## Factor for the mouse.
static var mouse_factor: float = 1.0
## Keys and mouse buttons chosen in the menu, by action. Others keep the project's.
static var bindings: Dictionary[StringName, InputEvent] = {}


## Back to how the project ships, without touching the file. Tests start from here.
static func use_defaults(tree: SceneTree) -> void:
	master_volume = 0.8
	music_volume = 0.8
	effects_volume = 0.8
	fullscreen = true
	vsync = true
	frame_cap = 3
	dither = true
	wobble = true
	shadows = 1
	mouse_factor = 1.0
	player_name = NetSession.DEFAULT_NAME
	bindings = {}
	apply(tree)


## Reads the file, if there is one, and applies it.
static func load_and_apply(tree: SceneTree, path: String = PATH) -> void:
	var file: ConfigFile = ConfigFile.new()
	is_loaded = true
	if file.load(path) == OK:
		master_volume = clampf(file.get_value("audio", "master", master_volume), 0.0, 1.0)
		music_volume = clampf(file.get_value("audio", "music", music_volume), 0.0, 1.0)
		effects_volume = clampf(file.get_value("audio", "effects", effects_volume), 0.0, 1.0)
		fullscreen = file.get_value("graphics", "fullscreen", fullscreen)
		vsync = file.get_value("graphics", "vsync", vsync)
		frame_cap = clampi(file.get_value("graphics", "frame_cap", frame_cap), 0, FRAME_CAPS.size() - 1)
		dither = file.get_value("graphics", "dither", dither)
		wobble = file.get_value("graphics", "wobble", wobble)
		shadows = clampi(file.get_value("graphics", "shadows", shadows), 0, SHADOW_SIZES.size() - 1)
		mouse_factor = clampf(file.get_value("controls", "mouse", mouse_factor), 0.1, 4.0)
		player_name = NetSession.clean_name(str(file.get_value("online", "name", player_name)))
		bindings = {}
		for action: StringName in REBINDABLE:
			var event: Variant = file.get_value("keys", action) if file.has_section_key("keys", action) else null
			if event is InputEventKey or event is InputEventMouseButton:
				bindings[action] = event
	apply(tree)


## Writes everything to the file.
static func save(path: String = PATH) -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("audio", "master", master_volume)
	file.set_value("audio", "music", music_volume)
	file.set_value("audio", "effects", effects_volume)
	file.set_value("graphics", "fullscreen", fullscreen)
	file.set_value("graphics", "vsync", vsync)
	file.set_value("graphics", "frame_cap", frame_cap)
	file.set_value("graphics", "dither", dither)
	file.set_value("graphics", "wobble", wobble)
	file.set_value("graphics", "shadows", shadows)
	file.set_value("controls", "mouse", mouse_factor)
	file.set_value("online", "name", player_name)
	for action: StringName in bindings:
		file.set_value("keys", action, bindings[action])
	file.save(path)


## Hands everything on: sound buses, window and mouse pointer, the PS1 look and the input map.
static func apply(tree: SceneTree) -> void:
	for setting: StringName in BUSES:
		var bus: int = AudioServer.get_bus_index(BUSES[setting])
		if bus >= 0:
			var volume: float = _volume(setting)
			AudioServer.set_bus_mute(bus, volume <= 0.0)
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = FRAME_CAPS[frame_cap]
		MouseCursor.apply(DisplayServer.window_get_size().y)
	var style: Ps1Style = tree.get_first_node_in_group(Ps1Style.GROUP) as Ps1Style if tree != null else null
	if style != null:
		style.dither = 1.0 if dither else 0.0
		style.wobble = 1.0 if wobble else 0.0
		style.shadow_size = SHADOW_SIZES[shadows]
	_apply_bindings()


## Binds an action to a key or mouse button, instead of whatever keyboard and mouse had. A gamepad
## keeps its buttons.
static func rebind(action: StringName, event: InputEvent) -> void:
	bindings[action] = event
	_apply_bindings()


## Back to the keys the project ships with.
static func reset_bindings() -> void:
	bindings = {}
	_apply_bindings()


## Returns the first key or mouse button of an action, or null.
static func binding_of(action: StringName) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			return event
	return null


static func _volume(setting: StringName) -> float:
	match setting:
		&"music_volume":
			return music_volume
		&"effects_volume":
			return effects_volume
	return master_volume


static func _apply_bindings() -> void:
	InputMap.load_from_project_settings()
	for action: StringName in bindings:
		if not InputMap.has_action(action):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey or event is InputEventMouseButton:
				InputMap.action_erase_event(action, event)
		InputMap.action_add_event(action, bindings[action])

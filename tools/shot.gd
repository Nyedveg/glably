class_name ShotTool
extends SceneTree
## Screenshots without playing, for checking looks: runs a [ShotPlan] against the real game in a window
## and saves PNGs at the game's resolution. Not part of the game; start it with tools/shot.sh.
##
## Maps are set up like the tests set up theirs: the scripted input stands in for the devices, the menus
## stay shut and characters are saved to a file of its own, never the real one.

const SAVE_FILE: String = "user://shot_characters.json"

## Where pictures go.
var out_dir: String = ""
## The map or scene shown.
var map: Node
## The map's player, or null in a lone scene.
var player: Player
## Drives the player, see [ScriptedInputSource].
var input: ScriptedInputSource

var _camera: Camera3D


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: tools/shot.sh plan.gd [out dir]")
		quit(2)
		return
	out_dir = args[1] if args.size() > 1 else ProjectSettings.globalize_path("res://.godot/tools/shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var script: GDScript = load(args[0]) as GDScript
	var plan: ShotPlan = script.new() as ShotPlan if script != null else null
	if plan == null:
		printerr("not a ShotPlan: ", args[0])
		quit(2)
		return
	_run.call_deferred(plan)


func _run(plan: ShotPlan) -> void:
	await plan.run(self)
	for suffix: String in ["", ".tmp", ".broken"]:
		DirAccess.remove_absolute(SAVE_FILE + suffix)
	await ChipSound.stop_all(self)
	quit()


## Loads a map with its shell and hands the player to [member input]. Waits until it has settled.
func play_map(path: String) -> void:
	_clear()
	map = (load(path) as PackedScene).instantiate()
	(map.get_node("Shell/StartMenu") as StartMenu).loads_settings = false
	(map.get_node("Shell/CharacterSlots") as CharacterSlots).save_path = SAVE_FILE
	(map.get_node("Shell/CharacterSlots") as CharacterSlots).home_map = ""
	root.add_child(map)
	LootDropper.world_seed = 1
	(map.get_node("Shell/StartMenu") as StartMenu).visible = false
	# F4's text would cover the pictures; [code]shot.map.get_node("Shell/DebugOverlay").visible[/code] brings it back.
	(map.get_node("Shell/DebugOverlay") as CanvasLayer).visible = false
	GameSettings.use_defaults(self)
	NetSession.is_private = true
	GameSettings.fullscreen = false
	GameSettings.apply(self)
	player = map.get_node("Shell/Player") as Player
	input = ScriptedInputSource.new()
	root.add_child(input)
	player.input_source = input
	await ticks(10)


## Shows one scene alone, under a plain sky and a sun, e.g. a model. Returns it.
func show_scene(path: String) -> Node3D:
	_clear()
	var world: Node3D = Node3D.new()
	map = world
	root.add_child(world)
	var environment: WorldEnvironment = WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.3, 0.35, 0.45)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.7, 0.7, 0.8)
	world.add_child(environment)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.shadow_enabled = true
	world.add_child(sun)
	# A floor at height 0, so that bodies that fall (enemies) stand on something.
	var floor_body: StaticBody3D = StaticBody3D.new()
	var floor_shape: CollisionShape3D = CollisionShape3D.new()
	var floor_box: BoxShape3D = BoxShape3D.new()
	floor_box.size = Vector3(40.0, 1.0, 40.0)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var floor_look: BoxMesh = BoxMesh.new()
	floor_look.size = floor_box.size
	floor_look.material = load("res://resources/materials/stone_floor.tres") as Material
	floor_mesh.mesh = floor_look
	floor_body.add_child(floor_mesh)
	floor_body.position.y = -0.5
	world.add_child(floor_body)
	var shown: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	world.add_child(shown)
	return shown


## Films from a free camera at [param from], looking at [param at].
func look_from(from: Vector3, at: Vector3, fov: float = 50.0) -> void:
	if _camera == null or not is_instance_valid(_camera):
		_camera = Camera3D.new()
		map.add_child(_camera)
	_camera.fov = fov
	_camera.look_at_from_position(from, at, Vector3.UP if absf((at - from).normalized().y) < 0.99 else Vector3.FORWARD)
	_camera.make_current()


## Films with the player's own camera again, turned to [param yaw] and [param pitch] (degrees below the
## horizon), as in play.
func follow(yaw: float, pitch: float) -> void:
	var camera: FollowCamera = map.get_node("Shell/FollowCamera") as FollowCamera
	camera.yaw = yaw
	camera.pitch = pitch
	camera.make_current()
	camera.snap_to_target()


## Puts the player at a place on the ground, facing [param facing] (the yaw in degrees).
func place(where: Vector3, facing: float = 0.0) -> void:
	player.global_position = where
	player.velocity = Vector3.ZERO
	player.movement.motor.facing = Vector2(-sin(deg_to_rad(facing)), -cos(deg_to_rad(facing)))
	input.aim = player.movement.motor.facing
	player.reset_physics_interpolation()


## Makes the player a fresh character of a class at a level.
func set_class(id: StringName, level: int = 1) -> void:
	player.queue_class(id)
	await ticks(2)
	player.progression.queue_level(level)
	await ticks(2)


## Puts an item into the bag. [param rank] is the tier, 0 the lowest.
func give(id: String, rank: int = 0) -> ItemInstance:
	var data: ItemData = load("res://resources/items/%s.tres" % id) as ItemData
	var item: ItemInstance = ItemInstance.create(data, ItemQuality.all()[rank])
	player.inventory.pick_up(item)
	return item


## Puts an item on, in the slot it fits.
func wear(id: String, rank: int = 0) -> ItemInstance:
	var item: ItemInstance = give(id, rank)
	player.inventory.apply(InventoryCommand.to_slot(item, InventoryCommand.ANY_SLOT))
	player.refresh_stats()
	return item


## Adds a scene to the map where the player lives, at [param where]. Returns it.
func add(path: String, where: Vector3) -> Node3D:
	var made: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	made.position = where
	(player.get_parent() if player != null else map).add_child(made)
	made.reset_physics_interpolation()
	return made


## Gives a body that has [Statuses] a status from resources/statuses, e.g. "burning".
func apply_status(body: Node, id: String) -> void:
	Statuses.find_in(body).apply(load("res://resources/statuses/%s.tres" % id) as StatusData, player)


## Opens the inventory, or closes it.
func show_inventory(open: bool = true) -> void:
	(map.get_node("Shell/InventoryScreen") as InventoryScreen).set_open(open)


## Waits for drawn frames.
func wait(frames: int = 1) -> void:
	for i: int in frames:
		await process_frame


## Waits for simulated ticks.
func ticks(count: int = 1) -> void:
	for i: int in count:
		await physics_frame


## Saves what is on the screen as [param name].png in [member out_dir].
func snap(picture: String) -> void:
	# A frame for what just changed (a camera, a status) to be drawn at all.
	await process_frame
	await RenderingServer.frame_post_draw
	var path: String = out_dir.path_join(picture + ".png")
	root.get_texture().get_image().save_png(path)
	print("shot: ", path)


func _clear() -> void:
	if map != null and is_instance_valid(map):
		map.queue_free()
	if input != null and is_instance_valid(input):
		input.queue_free()
	map = null
	player = null
	_camera = null

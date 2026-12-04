class_name Round23Tests
extends RefCounted
## Round 23: steps met at an angle, icons drawn at the size they are shown, Weak from the Mace, the
## tome's cone, damage numbers on the screen, shots that stay stuck and bullet holes, the warp stone,
## dropped items that arc, prompts that leave the mouse alone, and patches drawn in front of what is
## under them.

## Free ground for a step, away from the rest.
const STEPS: Vector3 = Vector3(16.0, 0.0, 34.0)
const ESTATE: String = "res://scenes/maps/estate.tscn"

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	items.clear()
	player.queue_class(&"assassin")
	await t.step(2)
	await _test_steps_at_an_angle()
	_test_icons()
	_test_edge_forward()
	await _test_tome_cone()
	await _test_numbers_on_screen()
	await _test_stuck_shots()
	await _test_warp_stone()
	await _test_drop_arc()
	_test_quiet_prompts()
	items.clear()


# --- Steps ---

func _test_steps_at_an_angle() -> void:
	# Its south face at z = STEPS.z - 1.
	var low: BlockoutBox = BlockoutBox.new()
	low.size = Vector3(8.0, 0.3, 3.0)
	player.get_parent().add_child(low)
	low.global_position = STEPS + Vector3(0.0, 0.0, -2.5)
	for degrees: float in [45.0, 65.0]:
		await t.place(STEPS + Vector3(-2.5, 0.05, 1.0))
		t.input.move = Vector2(sin(deg_to_rad(degrees)), -cos(deg_to_rad(degrees)))
		await t.step_until(func() -> bool: return player.global_position.z < STEPS.z - 1.6, 60)
		t.input.move = Vector2.ZERO
		var on_top: float = player.global_position.y - STEPS.y
		t.check("a low step met %d° from head on is walked up too" % degrees, absf(on_top - 0.3) < 0.05 and player.global_position.z < STEPS.z - 1.6 and player.movement.motor.on_floor, [on_top, player.global_position])
	low.queue_free()
	await t.step(2)


# --- Icons ---

func _test_icons() -> void:
	var icons: ItemIcons = player.get_parent().get_node("InventoryScreen/ItemIcons") as ItemIcons
	var rapier: ItemInstance = ItemInstance.create(ItemTests.load_item("rapier"))
	var cells: Vector2i = rapier.data.grid_size * icons.cell_size
	var small: Texture2D = icons.get_icon(rapier, cells / 3)
	t.check("an icon shown smaller than its cells is drawn at that size, not shrunk", Vector2i(small.get_size()) == cells / 3 and Vector2i(icons.get_icon(rapier).get_size()) == cells and small != icons.get_icon(rapier), small.get_size())


# --- Holding weapons ---

func _test_edge_forward() -> void:
	var edges: Array[Vector3] = []
	for id: String in ["handaxe", "battle_axe"]:
		for side: float in [1.0, -1.0]:
			var pose: HandPose = HandMotion.idle(ItemTests.load_item(id) as WeaponData, side, 0.0, false, false)
			var angles: Vector3 = Vector3(deg_to_rad(pose.angles.x), deg_to_rad(pose.angles.y), deg_to_rad(pose.angles.z))
			# The blade is the model's -Y (a hand mirrors it in X); the front is -Z of the facing.
			edges.append(Basis.from_euler(angles) * Vector3.DOWN)
	t.check("an axe is held with its blade to the front, in either hand", edges.all(func(edge: Vector3) -> bool: return edge.dot(Vector3.FORWARD) > 0.5), edges)


# --- The tome's cone ---

func _test_tome_cone() -> void:
	player.queue_class(&"caster")
	await t.place(TestRunner.OPEN_GROUND)
	items.clear()
	var tome: ItemInstance = items.wear("fire_tome", Equipment.Slot.WEAPON_RIGHT)
	player.stats.gloop = 100.0
	await t.step(3)
	var motes: ChannelMotes = player.get_node("HandRight").find_children("*", "ChannelMotes", true, false)[0] as ChannelMotes
	var cone: MeshInstance3D = motes._cone
	t.input.attack = true
	await t.step(30)
	var attack: AttackData = (tome.data as WeaponData).primary
	var reach: float = attack.radius * player.get_node("BlobVisual").current_size()
	var rim: float = (cone.mesh as CylinderMesh).bottom_radius * cone.transform.basis.get_scale().x
	t.check("a tome's stream shows the cone it hits", cone.visible and absf(rim - reach * sin(deg_to_rad(attack.cone_angle * 0.5))) < 0.01, [cone.visible, rim])
	t.input.attack = false
	await t.step(30)
	t.check("only while it streams", not cone.visible, "")
	player.stats.reset()
	items.clear()
	player.queue_class(&"assassin")
	await t.step(2)


# --- Damage numbers ---

func _test_numbers_on_screen() -> void:
	await t.place(TestRunner.OPEN_GROUND)
	await t.step(5)
	var camera: Camera3D = player.get_viewport().get_camera_3d()
	var ahead: Vector3 = -camera.global_basis.z
	var near: DamageNumber = DamageNumber.spawn(player.get_parent(), camera.global_position + ahead * 4.0, 7.0, DamageType.Kind.PHYSICAL, false)
	var far: DamageNumber = DamageNumber.spawn(player.get_parent(), camera.global_position + ahead * 40.0, 7.0, DamageType.Kind.PHYSICAL, false)
	await t.step(2)
	var near_label: Node2D = near._label
	var far_label: Node2D = far._label
	t.check("damage numbers are drawn on the screen, over the picture", near_label.get_parent() is CanvasLayer and (near_label.get_parent() as CanvasLayer).layer == DamageNumber.SCREEN_LAYER and near_label.visible, near_label.get_parent())
	t.check("the same size near and far", near_label.scale == far_label.scale and near.font_size == far.font_size and far_label.visible, [near_label.scale, far_label.scale])
	near.queue_free()
	far.queue_free()


# --- Shots that stay ---

func _test_stuck_shots() -> void:
	await t.place(STEPS + Vector3(0.0, 0.05, 2.0))
	var wall: BlockoutBox = BlockoutBox.new()
	wall.size = Vector3(4.0, 3.0, 0.4)
	player.get_parent().add_child(wall)
	wall.global_position = STEPS + Vector3(0.0, 0.0, -2.0)
	await t.step(2)
	var start: Vector3 = STEPS + Vector3(0.0, 1.0, 0.5)
	var arrow: ProjectileData = (load("res://resources/projectiles/arrow.tres") as ProjectileData).duplicate() as ProjectileData
	arrow.stick_time = 0.3
	Projectile.launch(player.get_parent(), arrow, start, start, Vector3.FORWARD, player)
	await t.step(20)
	var stuck: Array[StuckShot] = _stuck()
	t.check("an arrow stays stuck in the wall it hit", stuck.size() == 1 and stuck[0]._hole == null and stuck[0].get_child_count() == 1 and absf(stuck[0].global_position.z - (STEPS.z - 1.8)) < 0.4, stuck.size())
	await t.step(20)
	t.check("for a while", _stuck().is_empty(), _stuck().size())
	Projectile.launch(player.get_parent(), load("res://resources/projectiles/bullet.tres") as ProjectileData, start, start, Vector3.FORWARD, player)
	await t.step(1)
	stuck = _stuck()
	t.check("a bullet leaves a hole in it instead", stuck.size() == 1 and stuck[0]._hole is Decal and stuck[0].global_basis.y.dot(Vector3.BACK) > 0.99, stuck.size())
	var crate: RigidBody3D = (load("res://scenes/props/crate.tscn") as PackedScene).instantiate() as RigidBody3D
	player.get_parent().add_child(crate)
	crate.global_position = STEPS + Vector3(3.0, 0.5, 0.0)
	await t.step(5)
	for shot: StuckShot in _stuck():
		shot.free()
	Projectile.launch(player.get_parent(), arrow, STEPS + Vector3(3.0, 0.5, 2.0), STEPS + Vector3(3.0, 0.5, 2.0), Vector3.FORWARD, player)
	await t.step(10)
	t.check("but not in what moves", _stuck().is_empty(), _stuck().size())
	crate.queue_free()
	wall.queue_free()
	await t.step(2)


func _stuck() -> Array[StuckShot]:
	var found: Array[StuckShot] = []
	for node: Node in player.get_parent().get_children():
		if node is StuckShot and not node.is_queued_for_deletion():
			found.append(node as StuckShot)
	return found


# --- The warp stone ---

func _test_warp_stone() -> void:
	items.clear()
	await t.place(TestRunner.OPEN_GROUND)
	var stone: ItemInstance = items.give("warp_stone")
	var data: ConsumableData = stone.data as ConsumableData
	t.check("a warp stone leads to Glably's Estate, has no size and is needed away from it", data.warp_to == ESTATE and not data.has_size() and ConsumableData.map_of(player) != ESTATE and data.is_useful(player), ConsumableData.map_of(player))
	var was_dry: bool = Travel.dry_run
	Travel.dry_run = true
	Travel.last_destination = ""
	player.hotbar.use_item(stone.uid)
	await t.step(2)
	t.check("using it goes there, used up", Travel.last_destination == ESTATE and player.inventory.find(stone.uid) == null, Travel.last_destination)
	Travel.dry_run = was_dry
	player.hotbar.reset()
	items.clear()


# --- Dropped items ---

func _test_drop_arc() -> void:
	await t.place(TestRunner.OPEN_GROUND)
	var from: Vector3 = player.global_position + Vector3.UP * DropPoint.HEIGHT
	var lands: Vector3 = player.global_position + Vector3(1.3, 0.0, 0.0)
	var dropped: WorldItem = WorldItem.spawn(player.get_parent(), ItemInstance.create(ItemTests.load_item("leaf_pin")), lands, 0.0, from)
	await t.step(1)
	var early: Vector3 = dropped._display.global_position
	t.check("a dropped item lies where it lands at once", dropped.global_position.is_equal_approx(lands), dropped.global_position)
	t.check("but its model pops out of who dropped it", early.distance_to(from + Vector3.UP * dropped.float_height) < 0.5 and not dropped._light.visible, early - from)
	var highest: float = early.y
	for i: int in 30:
		await t.step(1)
		highest = maxf(highest, dropped._display.global_position.y)
	var resting: Vector3 = dropped._display.global_position
	t.check("and arcs over to it", highest > from.y + dropped.float_height + 0.2 and Vector2(resting.x, resting.z).distance_to(Vector2(lands.x, lands.z)) < 0.05 and dropped._light.visible, [highest, resting])
	dropped.queue_free()
	await t.step(1)


# --- Prompts ---

func _test_quiet_prompts() -> void:
	var prompts: WorldPrompts = player.get_parent().get_node("WorldPrompts") as WorldPrompts
	var loud: Array[String] = []
	for panel: WorldPanel in [prompts.item_panel, prompts.player_panel, prompts.talk_panel]:
		if panel.content.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			loud.append(panel.content.get_class())
	t.check("prompts on the screen leave the mouse to the view", loud.is_empty(), loud)
	var patch: GeometryInstance3D = t.map.get_node("SpawnArea/Patch") as GeometryInstance3D
	t.check("a patch is drawn a step in front of the floor it lies on", is_equal_approx(float(patch.get_instance_shader_parameter(&"depth_layer")), 1.0), patch.get_instance_shader_parameter(&"depth_layer"))

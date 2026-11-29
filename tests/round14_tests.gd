class_name Round14Tests
extends RefCounted
## Faster projectiles, hitscan guns, the Blunderbuss, the line of hooks, and checks the bug run of round
## 13 asked for.

const SPOT: Vector3 = Vector3(-30.0, 0.05, 46.0)
const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")

var t: TestRunner
var items: ItemTests
var player: Player
var tiers: Array[ItemQuality]


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	tiers = ItemQuality.all()


func run() -> void:
	_test_speeds()
	_test_cone()
	await _test_hitscan()
	await _test_hitscan_wall()
	await _test_blunderbuss()
	await _test_hook_line()
	await _test_menu_gaps()
	_test_bottom_gaps()
	await _test_statistics_gaps()
	items.clear()
	player.queue_class(&"rogue")
	await t.place(SPOT)
	items.clear()


# --- Projectiles ---

func _test_speeds() -> void:
	var arrow: ProjectileData = load("res://resources/projectiles/arrow.tres") as ProjectileData
	t.check("arrows fly half again as fast", is_equal_approx(arrow.speed, 63.0), arrow.speed)
	# The same arc: how far it drops over a distance stays the same.
	t.check("and fall along the same arc", is_equal_approx(arrow.gravity / (arrow.speed * arrow.speed), 9.0 / (42.0 * 42.0)), arrow.gravity)
	var hook: ProjectileData = load("res://resources/projectiles/grapnel_hook.tres") as ProjectileData
	var chain: ProjectileData = load("res://resources/projectiles/chain_hook.tres") as ProjectileData
	t.check("hooks reach as far as before", absf(hook.speed * hook.lifetime - 16.0) < 1.0 and absf(chain.speed * chain.lifetime - 7.0) < 0.5, [hook.speed * hook.lifetime, chain.speed * chain.lifetime])
	var slow: Array[String] = []
	for file: String in DirAccess.get_files_at("res://resources/projectiles/"):
		var data: ProjectileData = load("res://resources/projectiles/" + file) as ProjectileData
		if data != null and not data.hitscan and data.speed < 22.0:
			slow.append(file)
	t.check("nothing is slow any more", slow.is_empty(), slow)
	t.check("guns hit at once", (load("res://resources/projectiles/bullet.tres") as ProjectileData).hitscan and (load("res://resources/projectiles/pellet.tres") as ProjectileData).hitscan, "")


func _test_cone() -> void:
	var shot: AttackData = load("res://resources/attacks/blunderbuss_shot.tres") as AttackData
	var look: Vector3 = Vector3(0.3, 0.1, -1.0).normalized()
	var angles: Array[float] = []
	var sides: Array[float] = []
	for i: int in shot.projectile_count:
		var direction: Vector3 = CombatController.shot_direction(shot, look, i)
		angles.append(rad_to_deg(direction.angle_to(look)))
		sides.append(direction.y)
	t.check("pellets fly in a cone: one in the middle, the rest on a ring", is_zero_approx(angles[0]) and angles.slice(1).all(func(angle: float) -> bool: return absf(angle - shot.spread * 0.5) < 0.01), angles)
	t.check("above and below the aim too", sides.max() > look.y + 0.03 and sides.min() < look.y - 0.03, sides)
	var fan: AttackData = shot.duplicate() as AttackData
	fan.cone = false
	t.check("a fan stays flat", is_equal_approx(CombatController.shot_direction(fan, Vector3.FORWARD, 0).y, 0.0) and is_equal_approx(CombatController.shot_direction(fan, Vector3.FORWARD, 6).y, 0.0), "")


func _test_hitscan() -> void:
	player.queue_class(&"marksman")
	await t.place(SPOT)
	items.clear()
	items.wear("flintlock")
	player.stats.critical_chance = -1.0
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -40.0))
	await t.step(3)
	var taken: Array[int] = []
	Stats.find_in(dummy).damaged.connect(func(_amount: float, _type: DamageType.Kind, _critical: bool) -> void: taken.append(player.tick))
	_aim_at(dummy)
	var fired: Array[int] = []
	var listen: Callable = func(_projectile: Projectile) -> void: fired.append(player.tick)
	player.combat.projectile_launched.connect(listen)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(8)
	player.combat.projectile_launched.disconnect(listen)
	t.check("a bullet hits 40 m away in the tick it is fired", taken.size() == 1 and fired.size() == 1 and taken[0] == fired[0], [taken, fired])
	var streaks: Array[Node] = player.get_parent().find_children("*", "Tracer", false, false)
	t.check("leaving a streak that fades", streaks.is_empty(), streaks.size())
	dummy.queue_free()
	var far: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -66.0))
	await t.step(80)
	taken.clear()
	Stats.find_in(far).damaged.connect(func(_amount: float, _type: DamageType.Kind, _critical: bool) -> void: taken.append(player.tick))
	_aim_at(far)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(30)
	t.check("but not beyond 60 m", taken.is_empty(), taken)
	far.queue_free()
	player.stats.critical_chance = 0.0
	player.refresh_stats()
	items.clear()
	await t.step(2)


func _test_hitscan_wall() -> void:
	await t.place(SPOT)
	items.wear("flintlock")
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -12.0))
	var wall: BlockoutBox = BlockoutBox.new()
	wall.size = Vector3(4.0, 4.0, 0.5)
	wall.position = SPOT + Vector3(0.0, 0.0, -6.0)
	player.get_parent().add_child(wall)
	await t.step(3)
	var streak: Array[Tracer] = []
	var listen: Callable = func(node: Node) -> void:
		if node is Tracer:
			streak.append(node as Tracer)
	player.get_parent().child_entered_tree.connect(listen)
	_aim_at(dummy)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	var tip: Vector3 = Vector3.INF
	for i: int in 10:
		await t.step(1)
		if not streak.is_empty() and is_instance_valid(streak[0]) and tip == Vector3.INF:
			tip = streak[0].global_transform * Vector3(0.0, 0.0, -0.5)
	player.get_parent().child_entered_tree.disconnect(listen)
	t.check("walls stop bullets", Stats.find_in(dummy).health == 100.0, Stats.find_in(dummy).health)
	t.check("and the streak ends at the wall", streak.size() == 1 and absf(tip.z - (SPOT.z - 5.75)) < 0.3, tip)
	wall.queue_free()
	dummy.queue_free()
	items.clear()
	await t.step(2)


func _test_blunderbuss() -> void:
	var gun: WeaponData = ItemTests.load_item("blunderbuss") as WeaponData
	t.check("the blunderbuss is a two-handed gun", gun.is_two_handed() and gun.ammo == WeaponData.Ammo.BULLET and gun.style == WeaponData.Style.RANGED and gun.has_valid_size(), gun.grid_size)
	t.check("it drops and lies in the map", (load("res://resources/loot/dummy_loot.tres") as LootTable).entries.any(func(entry: LootEntry) -> bool: return entry.item == gun), "")
	player.queue_class(&"marksman")
	await t.place(SPOT)
	items.clear()
	items.wear("blunderbuss")
	player.stats.critical_chance = -1.0
	var near: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -3.0))
	var hits: Array[float] = []
	Stats.find_in(near).damaged.connect(func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: hits.append(amount))
	await t.step(3)
	_aim_at(near)
	var shots: Array[int] = [0]
	var count: Callable = func(_projectile: Projectile) -> void: shots[0] += 1
	player.combat.projectile_launched.connect(count)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	# A sluggish weapon: its windup is longer too.
	await t.step(10)
	player.combat.projectile_launched.disconnect(count)
	var pellet: float = player.combat.total_damage(gun.primary, player.inventory.equipment.get_item(Equipment.Slot.WEAPON_RIGHT))
	t.check("seven pellets at once", shots[0] == 7, shots[0])
	t.check("up close they all hit", hits.size() == 7 and is_equal_approx(hits[0], pellet), [hits.size(), hits])
	near.queue_free()
	# Two seconds a shot.
	await t.step(130)
	var far: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -18.0))
	hits.clear()
	Stats.find_in(far).damaged.connect(func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: hits.append(amount))
	await t.step(3)
	_aim_at(far)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(10)
	t.check("further away fewer do", hits.size() >= 1 and hits.size() < 7, hits.size())
	far.queue_free()
	var card: ItemCard = ItemCard.of(ItemInstance.create(gun, tiers[13]), player)
	t.check("its card names its lines", card.row("Luck") != null and card.row("Critical damage") != null, card.rows.size())
	t.check("and the pellets", ItemCard.of(ItemInstance.create(gun), player).row("Damage").value.begins_with("7 x "), ItemCard.of(ItemInstance.create(gun), player).row("Damage").value)
	player.stats.critical_chance = 0.0
	player.refresh_stats()
	items.clear()
	await t.step(100)


# --- The line of hooks ---

func _test_hook_line() -> void:
	player.queue_class(&"marksman")
	await t.place(SPOT)
	items.clear()
	var data: ProjectileData = load("res://resources/projectiles/grapnel_hook.tres") as ProjectileData
	var start: Vector3 = player.global_position + Vector3.UP * CombatController.CENTER_HEIGHT
	var direction: Vector3 = Vector3(1.0, 0.4, -0.3).normalized()
	var hook: Projectile = Projectile.launch(player.get_parent(), data, start, start + direction * 0.6, direction, player)
	await t.step(4)
	hook._process(0.0)
	var line: MeshInstance3D = hook._tether
	var to: Vector3 = hook.get_global_transform_interpolated().origin
	var from: Vector3 = player.get_global_transform_interpolated().origin + Vector3.UP * CombatController.CENTER_HEIGHT
	var ends: Array[Vector3] = [line.global_transform * Vector3(0.0, 0.0, 0.5), line.global_transform * Vector3(0.0, 0.0, -0.5)]
	t.check("the line of a hook runs from the shooter to the hook, whatever the direction", ends[0].distance_to(from) < 0.05 and ends[1].distance_to(to) < 0.05, [ends, from, to])
	var thin: float = (line.global_transform.basis * Vector3(1.0, 0.0, 0.0)).length()
	t.check("and stays thin", absf(thin - 1.0) < 0.01, thin)
	hook.queue_free()
	await t.step(2)
	var wall: BlockoutBox = BlockoutBox.new()
	wall.size = Vector3(8.0, 10.0, 1.0)
	wall.position = SPOT + Vector3(0.0, -0.05, -11.0)
	player.get_parent().add_child(wall)
	await t.step(3)
	var aim: Vector3 = (SPOT + Vector3(0.0, 6.0, -10.5) - (player.global_position + Vector3.UP * CombatController.CENTER_HEIGHT)).normalized()
	var landed: Projectile = Projectile.launch(player.get_parent(), data, player.global_position + Vector3.UP * CombatController.CENTER_HEIGHT, player.global_position + Vector3.UP * CombatController.CENTER_HEIGHT + aim * 0.6, aim, player)
	await t.step(16)
	t.check("when it lands the line stays while the marksman is pulled", is_instance_valid(landed) and landed.is_holding() and landed._tether != null, "")
	await t.step(50)
	t.check("then it is gone", not is_instance_valid(landed), "")
	wall.queue_free()
	player.statuses.clear()
	await t.place(SPOT)


# --- Gaps the bug run of round 13 found ---

func _test_menu_gaps() -> void:
	var screen: InventoryScreen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	var panel: InventoryPanel = screen.get_node("Panel") as InventoryPanel
	var camera: FollowCamera = player.get_parent().get_node("FollowCamera") as FollowCamera
	var crosshair: Control = player.get_parent().get_node("Hud/Crosshair") as Control
	player.queue_class(&"marksman")
	await t.place(SPOT)
	await t.step(2)
	t.check("a bow shows the crosshair", crosshair.visible, "")
	screen.set_open(true)
	await t.step(60)
	t.check("not with the inventory open", not crosshair.visible, "")
	var lens: Camera3D = panel.view.camera()
	var near: float = lens.global_position.distance_to(player.global_position)
	t.check("the free screen is left of the whole panel", panel.free_width() == panel.size.x - InventoryPanel.EQUIP_WIDTH - InventoryPanel.PANEL_SIZE.x, panel.free_width())
	screen.set_open(false)
	await t.step(60)
	player.statuses.apply(load("res://resources/statuses/giant.tres") as StatusData, player)
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	await t.step(2)
	screen.set_open(true)
	await t.step(60)
	var grown: float = player.stats.total_size()
	t.check("a larger character is seen from further away in its view", lens.global_position.distance_to(player.global_position) > near * 1.1 and grown > 1.1, [near, lens.global_position.distance_to(player.global_position), grown])
	var thing: ItemInstance = items.give("leaf_pin")
	panel._dragged = thing
	panel._mouse = panel.origin() + Vector2(20.0, 320.0)
	t.check("letting go on the menu drops nothing", panel._drop_command() == null, panel._drop_command())
	panel._mouse = panel.equipment_origin() + Vector2(20.0, 320.0)
	t.check("nor on the equipment column", panel._drop_command() == null, panel._drop_command())
	panel._dragged = null
	screen.set_open(false)
	t.use_config(TestRunner.neutral_config())
	player.statuses.clear()
	items.clear()
	await t.step(60)


func _test_bottom_gaps() -> void:
	var bar: SlotBar = player.get_parent().get_node("Hud/SlotBar") as SlotBar
	var vitals: VitalsBar = player.get_parent().get_node("Hud/Vitals") as VitalsBar
	var level: LevelBar = player.get_parent().get_node("Hud/LevelBar") as LevelBar
	t.check("the health blob is right beside the slots", absf(bar.item_rect(0).position.x - (vitals.shape.center.x + vitals.shape.radius)) <= SlotBar.BLOB_GAP + 1.0, [bar.item_rect(0).position.x, vitals.shape.center.x])
	var line: PackedVector2Array = level.line_to(1.0)
	var straight: bool = true
	for point: Vector2 in line:
		straight = straight and is_equal_approx(point.y, line[0].y)
	t.check("the line of experience is straight", straight, line[floori(line.size() / 2.0)])


func _test_statistics_gaps() -> void:
	var escape: EscapeMenu = player.get_parent().get_node("EscapeMenu") as EscapeMenu
	var panel: StatisticsPanel = escape._statistics
	t.check("Statistics shows the own character", panel.player == player, panel.player)
	escape.open()
	escape._open_statistics()
	panel._mouse = Vector2(40.0, RecordsPage.TOP + 4.0)
	t.check("its rows explain themselves", panel.hovered_row() != null and panel.hovered_row().key == &"level", panel.hovered_row())
	escape.close()
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	player.progression.queue_level(20)
	await t.step(2)
	var top: CharacterSheet.Tip = CharacterSheet.tip(player, CharacterSheet.record_rows(player)[0])
	t.check("at level 20 the level tells the renown", top.part("Renown") != null and top.part("Next level adds") == null, top.parts.size())
	player.progression.reset()
	t.use_config(TestRunner.neutral_config())
	await t.step(2)


# --- Helpers ---

func _add(scene: PackedScene, offset: Vector3) -> Node3D:
	var made: Node3D = scene.instantiate() as Node3D
	made.position = SPOT + offset
	player.get_parent().add_child(made)
	made.reset_physics_interpolation()
	return made


func _aim_at(body: Node3D) -> void:
	t.input.look = (HitQuery.center_of(body) - CombatController.muzzle_position(player.global_position, t.input.aim)).normalized()

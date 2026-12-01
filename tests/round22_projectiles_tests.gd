class_name Round22ProjectilesTests
extends RefCounted
## Round 22, projectiles: shots leave the hand and go to the crosshair, weapon shots fly straight with a
## trail, guns flash and leave impacts, piercing shots, and held attacks that drain gloop over a cone.

const SPOT: Vector3 = Vector3(-30.0, 0.05, 46.0)
const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	_test_straight()
	await _test_crosshair()
	await _test_trail()
	await _test_gun_looks()
	await _test_pierce()
	await _test_channel()
	items.clear()
	player.queue_class(&"assassin")
	await t.place(SPOT)


func _test_straight() -> void:
	var bent: Array[String] = []
	var untrailed: Array[String] = []
	for file: String in DirAccess.get_files_at("res://resources/items/"):
		var weapon: WeaponData = load("res://resources/items/" + file) as WeaponData
		# Held cones (tomes) shoot nothing.
		if weapon == null or weapon.style != WeaponData.Style.RANGED or weapon.primary.projectile == null:
			continue
		var shot: ProjectileData = weapon.primary.projectile
		if shot.gravity != 0.0:
			bent.append(file)
		# Guns leave no trail; everything else that is shot does.
		if (shot.trail_color.a > 0.0) == shot.hitscan:
			untrailed.append(file)
	t.check("weapon shots do not fall", bent.is_empty(), bent)
	t.check("and leave a trail, except bullets", untrailed.is_empty(), untrailed)
	var flask: ProjectileData = load("res://resources/projectiles/poison_flask.tres") as ProjectileData
	t.check("thrown flasks still arc", flask.gravity > 0.0, flask.gravity)


func _test_crosshair() -> void:
	player.queue_class(&"ranger")
	await t.place(SPOT)
	items.clear()
	var wall: BlockoutBox = _wall(Vector3(0.0, 0.0, -10.0))
	player.statuses.apply(_grown())
	items.wear("flintlock", Equipment.Slot.WEAPON_RIGHT)
	items.wear("flintlock", Equipment.Slot.WEAPON_LEFT)
	var camera: FollowCamera = player.get_parent().get_node("FollowCamera") as FollowCamera
	var source: LocalInputSource = player.get_node("LocalInputSource") as LocalInputSource
	camera.yaw = 14.0
	camera.pitch = 3.0
	await t.step(60)
	var size: float = player.stats.total_size()
	var held: Array[float] = []
	for hand: CombatController.Hand in [CombatController.Hand.RIGHT, CombatController.Hand.LEFT]:
		var drawn: Node3D = player.get_node("HandRight" if hand == CombatController.Hand.RIGHT else "HandLeft") as Node3D
		held.append(drawn.global_position.distance_to(CombatController.muzzle_position(player.global_position, player.aim, size, hand)))
	t.check("a large body holds its guns where its shots leave", size > 1.9 and held.all(func(gap: float) -> bool: return gap < 0.15), [size, held])
	var hands: Array[CombatController.Hand] = []
	var misses: Array[float] = []
	for shot: int in 2:
		t.input.aim = source._view_direction()
		var target: Vector3 = _crosshair(camera)
		t.input.look = source._look_direction(t.input.aim)
		hands.append(player.combat.next_hand())
		misses.append((await _landing()).distance_to(target))
		await t.step(60)
	t.check("guns hit what the crosshair is on, from either hand", hands == [CombatController.Hand.RIGHT, CombatController.Hand.LEFT] and misses.all(func(distance: float) -> bool: return distance < 0.05), [hands, misses])
	items.clear()
	items.wear("crossbow")
	t.input.attack_alt = true
	await t.step(60)
	t.input.aim = source._view_direction()
	var point: Vector3 = _crosshair(camera)
	t.input.look = source._look_direction(t.input.aim)
	var miss: float = (await _landing()).distance_to(point)
	t.check("so do bolts, zoomed, flying straight", player.combat.is_zooming and miss < 0.25, miss)
	t.input.attack_alt = false
	t.input.aim = InputFrame.DEFAULT_AIM
	t.input.look = InputFrame.DEFAULT_LOOK
	camera.yaw = 0.0
	camera.pitch = 14.0
	wall.queue_free()
	player.statuses.clear()
	items.clear()
	await t.step(2)


func _test_trail() -> void:
	await t.place(SPOT)
	items.wear("crossbow")
	var wall: BlockoutBox = _wall(Vector3(0.0, 0.0, -10.0))
	await t.step(30)
	var hand: Node3D = player.get_node("HandRight") as Node3D
	var muzzles: Array[Vector3] = []
	var gaps: Array[float] = []
	var trails: Array[Streak] = []
	var listen: Callable = func(_projectile: Projectile) -> void:
		muzzles.append(player.combat.muzzle_at(player.global_position, player.aim))
		gaps.append(hand.global_position.distance_to(muzzles[0]))
		for node: Node in player.get_parent().get_children():
			if node is Streak and not node in trails:
				trails.append(node as Streak)
	player.combat.projectile_launched.connect(listen)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step_until(func() -> bool: return not muzzles.is_empty(), 20)
	player.combat.projectile_launched.disconnect(listen)
	var first: Vector3 = trails[0].points[0][0] if trails.size() == 1 and not trails[0].points.is_empty() else Vector3.INF
	t.check("a bolt is drawn from the muzzle, with a trail from there", muzzles.size() == 1 and first.distance_to(muzzles[0]) < 0.01, [first, muzzles])
	t.check("where the hand holds the crossbow as it shoots", gaps.size() == 1 and gaps[0] < 0.06, gaps)
	await t.step_until(func() -> bool: return _all(player.get_parent(), Projectile).is_empty(), 30)
	t.check("the trail stays a moment after the bolt is gone", trails.size() == 1 and is_instance_valid(trails[0]), "")
	await t.step(20)
	t.check("then it is gone too", trails.size() == 1 and not is_instance_valid(trails[0]), "")
	wall.queue_free()
	items.clear()
	await t.step(2)


func _test_gun_looks() -> void:
	await t.place(SPOT)
	items.wear("flintlock")
	await t.step(3)
	var floor_point: Vector3 = Vector3(SPOT.x, 0.0, SPOT.z - 4.0)
	t.input.look = (floor_point - player.combat.muzzle_at(player.global_position, t.input.aim)).normalized()
	var gun: Node3D = (player.get_node("HandRight") as FloatingHand).held()
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step_until(func() -> bool: return not _all(gun, MuzzleFlash).is_empty(), 10)
	var flashes: Array[Node] = _all(gun, MuzzleFlash)
	var barrel: Node3D = gun.get_node("Muzzle") as Node3D
	t.check("a gun flashes at its barrel", flashes.size() == 1 and (flashes[0] as Node3D).position.distance_to(barrel.position) < 0.3, flashes.size())
	var impacts: Array[Vector3] = []
	var tracers: int = 0
	for node: Node in player.get_parent().get_children():
		if node is Impact:
			impacts.append((node as Impact).global_position)
		tracers += 1 if node is Tracer else 0
	t.check("and a bullet in the floor shows an impact there, without a streak", impacts.size() == 1 and impacts[0].distance_to(floor_point) < 0.1 and tracers == 0, [impacts, tracers])
	await t.step(10)
	t.check("the flash is short", _all(gun, MuzzleFlash).is_empty(), "")
	items.clear()
	items.wear("crossbow")
	await t.step(3)
	gun = (player.get_node("HandRight") as FloatingHand).held()
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	var flashed: bool = await t.step_until(func() -> bool: return not _all(gun, MuzzleFlash).is_empty(), 10)
	t.check("bows and crossbows do not flash", not flashed, "")
	t.input.look = InputFrame.DEFAULT_LOOK
	items.clear()
	await t.step(30)


func _test_pierce() -> void:
	await t.place(SPOT)
	var dummies: Array[Node3D] = []
	for distance: float in [3.0, 5.0, 7.0]:
		dummies.append(_add(DUMMY, Vector3(0.0, 0.0, -distance)))
	await t.step(3)
	var bolt: ProjectileData = (load("res://resources/projectiles/crossbow_bolt.tres") as ProjectileData).duplicate() as ProjectileData
	bolt.pierce = 1
	var through: Array[float] = await _shoot_through(bolt, dummies)
	t.check("piercing shots pass through as many as they pierce, hitting each once", through == [10.0, 10.0, 0.0], through)
	var bullet: ProjectileData = (load("res://resources/projectiles/bullet.tres") as ProjectileData).duplicate() as ProjectileData
	bullet.pierce = 5
	var wall: BlockoutBox = _wall(Vector3(0.0, 0.0, -6.0), Vector3(4.0, 4.0, 0.3))
	await t.step(3)
	var taken: Array[float] = await _shoot_through(bullet, dummies)
	t.check("but the world stops them, hitscan too", taken == [10.0, 10.0, 0.0], taken)
	wall.queue_free()
	for dummy: Node3D in dummies:
		dummy.queue_free()
	await t.step(2)


## A held attack on a test-built weapon, like a tome: it hits in a cone in front while held.
func _test_channel() -> void:
	player.queue_class(&"caster")
	await t.place(SPOT)
	items.clear()
	var ahead: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -2.0))
	var behind: Node3D = _add(DUMMY, Vector3(0.0, 0.0, 2.0))
	var attack: AttackData = AttackData.new()
	attack.damage = 5.0
	attack.shape = AttackData.Shape.AROUND
	attack.radius = 3.0
	attack.cone_angle = 70.0
	attack.channel_interval = 0.25
	attack.gloop_per_second = 20.0
	attack.windup = 0.1
	attack.active = 0.1
	attack.recovery = 0.3
	attack.motion = &"channel"
	var tome: WeaponData = ItemTests.load_item("staff").duplicate() as WeaponData
	tome.primary = attack
	tome.fallback = null
	tome.scaling = null
	# Normal pace: 0.5 s at two attacks a second, so its timings are as they are written.
	tome.pace = WeaponData.Pace.NORMAL
	var item: ItemInstance = ItemInstance.create(tome)
	player.inventory.pick_up(item)
	player.inventory.apply(InventoryCommand.to_slot(item, Equipment.Slot.WEAPON_RIGHT))
	player.stats.gloop_regen = 0.0
	player.stats.gloop = 100.0
	player.stats.critical_chance = -1.0
	await t.step(3)
	var hits: Array[int] = []
	var listen: Callable = func(victims: Array[Node3D], _damage: float) -> void:
		if ahead in victims:
			hits.append(player.tick)
	player.combat.attack_hit.connect(listen)
	var motes: ChannelMotes = _all(player.get_node("HandRight"), ChannelMotes)[0] as ChannelMotes
	t.input.attack = true
	await t.step(61)
	var drained: float = 100.0 - player.stats.gloop
	var was_shown: bool = motes.emitting
	t.input.attack = false
	await t.step(30)
	var after: int = hits.size()
	var stopped: float = player.stats.gloop
	await t.step(30)
	player.combat.attack_hit.disconnect(listen)
	t.check("a held attack drains gloop per second while held", absf(drained - 20.0) < 0.5, drained)
	t.check("and hits what is in its cone every interval", after >= 3 and after <= 5 and is_equal_approx(Stats.find_in(ahead).health, 100.0 - player.combat.total_damage(attack, item) * after), [after, Stats.find_in(ahead).health])
	t.check("not what is behind", Stats.find_in(behind).health == 100.0, Stats.find_in(behind).health)
	t.check("letting go stops it", hits.size() == after and player.stats.gloop == stopped and player.combat.current == null and not motes.emitting, [hits.size(), after, player.stats.gloop, stopped])
	t.check("motes stream over the cone while it lasts", was_shown, "")
	player.stats.gloop = 8.0
	hits.clear()
	player.combat.attack_hit.connect(listen)
	var starved: Array[int] = []
	var hungry: Callable = func() -> void: starved.append(player.tick)
	player.combat.starved.connect(hungry)
	t.input.attack = true
	await t.step(90)
	t.check("it stops when the gloop runs out, and holding on does not start it again", starved.size() == 1 and hits.size() == 2 and player.combat.current == null, [starved, hits, player.stats.gloop])
	t.input.attack = false
	await t.step(2)
	player.combat.attack_hit.disconnect(listen)
	player.combat.starved.disconnect(hungry)
	player.stats.critical_chance = 0.0
	player.refresh_stats()
	player.stats.reset()
	ahead.queue_free()
	behind.queue_free()
	items.clear()
	await t.step(2)


# --- Helpers ---

## Children of [param parent] of a script class.
func _all(parent: Node, kind: Variant) -> Array[Node]:
	var found: Array[Node] = []
	for child: Node in parent.get_children():
		if is_instance_of(child, kind):
			found.append(child)
	return found


## Shoots [param data] from the body straight through the dummies; returns the damage each took.
func _shoot_through(data: ProjectileData, dummies: Array[Node3D]) -> Array[float]:
	for dummy: Node3D in dummies:
		Stats.find_in(dummy).reset()
	var start: Vector3 = player.global_position + Vector3.UP * 0.7
	Projectile.launch(player.get_parent(), data, start, start + Vector3.FORWARD * 0.6, Vector3.FORWARD, player, Hit.make(10.0, DamageType.Kind.PHYSICAL, start))
	for i: int in 20:
		await t.step(1)
	var taken: Array[float] = []
	for dummy: Node3D in dummies:
		taken.append(100.0 - Stats.find_in(dummy).health)
	return taken


## Clicks and returns where the shot landed: where it stopped, or for a bullet its impact on the wall.
func _landing() -> Vector3:
	var landed: Array[Vector3] = []
	var on_impact: Callable = func(point: Vector3, _victims: Array[Node3D]) -> void: landed.append(point)
	var listen: Callable = func(projectile: Projectile) -> void:
		if not projectile.data.hitscan:
			projectile.impacted.connect(on_impact)
	player.combat.projectile_launched.connect(listen)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	for i: int in 40:
		await t.step(1)
		for impact: Node in _all(player.get_parent(), Impact):
			landed.append((impact as Impact).global_position)
		if not landed.is_empty():
			break
	player.combat.projectile_launched.disconnect(listen)
	return landed[0] if not landed.is_empty() else Vector3.INF


## The point under the crosshair: straight ahead of the camera.
func _crosshair(camera: Camera3D) -> Vector3:
	var forward: Vector3 = -camera.global_basis.z
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + forward * 80.0, Projectile.COLLISION_MASK, [player.get_rid()])
	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] if not hit.is_empty() else Vector3.INF


## A status that makes the player twice as large.
func _grown() -> StatusData:
	var bonuses: StatBonuses = StatBonuses.new()
	bonuses.size = 1.0
	var grown: StatusData = StatusData.new()
	grown.id = &"test_grown"
	grown.duration = 60.0
	grown.bonuses = bonuses
	return grown


func _wall(offset: Vector3, size: Vector3 = Vector3(14.0, 10.0, 0.5)) -> BlockoutBox:
	var wall: BlockoutBox = BlockoutBox.new()
	wall.size = size
	wall.position = SPOT + offset
	player.get_parent().add_child(wall)
	return wall


func _add(scene: PackedScene, offset: Vector3) -> Node3D:
	var made: Node3D = scene.instantiate() as Node3D
	made.position = SPOT + offset
	player.get_parent().add_child(made)
	made.reset_physics_interpolation()
	return made

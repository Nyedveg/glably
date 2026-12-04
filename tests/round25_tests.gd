class_name Round25Tests
extends RefCounted
## Round 25: one hard landing for the thud and the Tank's shockwave, no vault while crouching, the
## longer dash and one that goes through what it already touches, training dummies that never go down.
## Stage 2: staffs with their own shots, flashes and explosions, a burning Fire Staff, lightning between
## chained enemies, harder Arcane scaling, tomes aimed by the view and costed per second, refusals with a
## sound, status effects on bodies.
## Stage 3: skeletons with swords and bows and a skeleton bull, in the Haunted Graveyard, in place of the
## strawman and the Big Ooze. Then: chasing and anger, animated bones that fall into a pile, loot capped by
## tier, halved armor, swirl portals with challenges, the Novice Necromancer and his rising, the Budget
## Phylactery, the Scroll of Skulls, homing.
## Stage 4: kills by kind and drops by tier in Records, saved; the inventory's Character page.

## Free ground, away from the rest.
const SPOT: Vector3 = Vector3(-30.0, 0.05, 40.0)
const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")
const SKELETON: PackedScene = preload("res://scenes/enemies/skeleton.tscn")
const ARCHER: PackedScene = preload("res://scenes/enemies/skeleton_archer.tscn")
const BULL: PackedScene = preload("res://scenes/enemies/skeleton_bull.tscn")
const GRAVEYARD: String = "res://scenes/maps/graveyard.tscn"
const NECROMANCER: PackedScene = preload("res://scenes/enemies/necromancer.tscn")

var t: TestRunner
var items: ItemTests
var player: Player
var _blocks: Array[Node] = []


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	items.clear()
	await _test_hard_landing()
	await _test_no_crouched_vault()
	await _test_long_dash()
	await _test_dash_through_touching()
	await _test_undying_dummy()
	await _test_fire_staff_burns()
	_test_staff_looks()
	await _test_chain_arc()
	_test_arcane_scaling()
	await _test_tome_follows_view()
	_test_view_in_frames()
	_test_tome_card()
	await _test_hotbar_refusals()
	await _test_status_effects()
	await _test_wands_aim()
	await _test_skeleton()
	await _test_archer()
	await _test_bull_charge()
	await _test_bull_walls()
	_test_graveyard()
	await _test_chase_and_aggro()
	_test_skeleton_numbers()
	await _test_bones()
	_test_armor_halved()
	_test_portals()
	await _test_new_stats()
	await _test_homing()
	await _test_necromancer()
	await _test_encounter()
	await _test_tallies()
	_test_tallies_saved()
	await _test_character_page()
	await _test_dual_wield()
	await _test_skulls_lose_invisible()
	await _test_new_character_goes_home()
	_test_phylactery_orb()
	await _test_falloff()
	await _test_dead_forest()
	await _test_boss_after_forest()
	_test_drops_after_forest()
	await _test_bone_crusher_kills()
	await _test_world_seed()
	_test_estate_npcs()
	player.queue_class(&"assassin")
	await t.place(TestRunner.OPEN_GROUND)
	items.clear()


func _as(id: StringName, level: int) -> void:
	player.queue_class(id)
	await t.place(SPOT)
	player.progression.queue_level(level)
	await t.step(2)
	items.clear()
	player.stats.reset()


func _add_dummy(offset: Vector3) -> Node3D:
	var dummy: Node3D = DUMMY.instantiate() as Node3D
	dummy.position = SPOT + offset
	player.get_parent().add_child(dummy)
	return dummy


func _add_block(size: Vector3, where: Vector3) -> void:
	var block: BlockoutBox = BlockoutBox.new()
	block.size = size
	block.position = where - Vector3(0.0, SPOT.y, 0.0)
	player.get_parent().add_child(block)
	_blocks.append(block)


func _clear_blocks() -> void:
	for block: Node in _blocks:
		block.get_parent().remove_child(block)
		block.queue_free()
	_blocks.clear()


# --- Stage 1 ---

func _test_hard_landing() -> void:
	var config: MovementConfig = player.movement.config
	t.check("hard landings start at 15 m/s, for the thud and the shockwave alike", is_equal_approx(config.hard_landing_speed, 15.0)
		and player.get_node("Sounds").get(&"heavy_speed") == null and load("res://resources/actions/charged_jump.tres").get(&"landing_speed") == null, config.hard_landing_speed)
	await _as(&"tank", 20)
	var dummy: Node3D = _add_dummy(Vector3(1.6, 0.0, 0.0))
	var speeds: Array[float] = []
	var record: Callable = func(speed: float) -> void: speeds.append(speed)
	player.movement.motor.landed.connect(record)
	await t.step(2)
	t.input.jump = true
	await t.step(40)
	t.input.release_all()
	await t.step_until(func() -> bool: return player.movement.motor.on_floor, 90)
	await t.step(2)
	player.movement.motor.landed.disconnect(record)
	var landing: float = speeds.back() if not speeds.is_empty() else 0.0
	t.check("a full jump lands softer than that, and a level 20 Tank's does not shake the ground", landing > 8.0 and landing < config.hard_landing_speed
		and Stats.find_in(dummy).health == 100.0, [landing, Stats.find_in(dummy).health])
	dummy.queue_free()
	await t.step(2)


func _test_no_crouched_vault() -> void:
	var vaulted: Array[bool] = []
	for crouched: bool in [true, false]:
		_clear_blocks()
		await _as(&"assassin", 1)
		_add_block(Vector3(6.0, 1.2, 4.0), SPOT + Vector3(0.0, 0.0, -2.65))
		await t.place(SPOT)
		t.input.move = TestRunner.NORTH
		t.input.crouch = crouched
		t.input.jump = true
		vaulted.append(await t.step_until(func() -> bool: return t.state() == MovementState.VAULT, 40))
		t.input.release_all()
		await t.step(2)
	_clear_blocks()
	t.check("no vault while crouch is held, but one without", vaulted == [false, true], vaulted)
	await t.step(2)


func _test_long_dash() -> void:
	var distances: Array[float] = []
	for level: int in [9, 10]:
		await _as(&"assassin", level)
		var start: Vector3 = player.global_position
		await t.double_tap(InputActions.MOVE_UP)
		await t.step(45)
		distances.append(start.z - player.global_position.z)
	var dash: DashAction = player.action.action as DashAction
	t.check("from level 10 a dash goes further", distances[1] > distances[0] + 1.0 and dash.long_duration > dash.duration, distances)
	t.check("its upgrade says so", dash.upgrade_names[0] == "Longer, cheaper dash", dash.upgrade_names[0])


func _test_dash_through_touching() -> void:
	await _as(&"assassin", 20)
	var near: Node3D = _add_dummy(Vector3(0.0, 0.0, -0.9))
	var next: Node3D = _add_dummy(Vector3(0.0, 0.0, -3.0))
	await t.step(2)
	await t.double_tap(InputActions.MOVE_UP)
	await t.step(40)
	t.check("a dash from right beside an enemy goes through it, and through the next one", Stats.find_in(near).health < 100.0
		and Stats.find_in(next).health < 100.0 and player.global_position.z < next.global_position.z - 0.5,
		[Stats.find_in(near).health, Stats.find_in(next).health, player.global_position.z - next.global_position.z])
	near.queue_free()
	next.queue_free()
	await t.step(2)


func _test_undying_dummy() -> void:
	await _as(&"assassin", 1)
	var dummy: Node3D = _add_dummy(Vector3(0.0, 0.0, -3.0))
	await t.step(2)
	var stats: Stats = Stats.find_in(dummy)
	var deaths: Array[int] = [0]
	stats.died.connect(func() -> void: deaths[0] += 1)
	var dealt: float = player.records.damage_dealt
	stats.take_hit(Hit.make(30.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, player))
	t.check("a dummy shows the damage it takes", is_equal_approx(stats.health, 70.0), stats.health)
	for i: int in 10:
		stats.take_hit(Hit.make(stats.total_max_health(), DamageType.Kind.PHYSICAL, Vector3.ZERO, player))
	t.check("and never goes down: what would finish it fills it up", deaths[0] == 0 and not stats.is_dead() and stats.health > 0.0, [deaths[0], stats.health])
	t.check("every hit still counts for who dealt it", player.records.damage_dealt - dealt >= 30.0 + 70.0 + 9.0 * stats.total_max_health() - 1.0, player.records.damage_dealt - dealt)
	dummy.queue_free()
	await t.step(2)


# --- Stage 2 ---

func _aim_at(body: Node3D) -> void:
	t.input.look = (HitQuery.center_of(body) - CombatController.muzzle_position(player.position, t.input.aim)).normalized()


func _test_fire_staff_burns() -> void:
	await _as(&"caster", 1)
	var dummy: Node3D = _add_dummy(Vector3(0.0, 0.0, -6.0))
	await t.step(2)
	items.wear("staff")
	_aim_at(dummy)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(40)
	t.check("the Fire Staff's shot burns what it hits, as the Frost Staff's slows", Statuses.find_in(dummy).has(&"burning"), "")
	t.input.release_all()
	dummy.queue_free()
	items.clear()
	await t.step(2)


func _test_staff_looks() -> void:
	var balls: Dictionary[String, ProjectileData] = {}
	for id: String in ["staff", "frost_staff", "storm_staff", "arcane_staff"]:
		balls[id] = (ItemTests.load_item(id) as WeaponData).primary.projectile
	var models: Array[String] = []
	for id: String in balls:
		if not balls[id].model.resource_path in models:
			models.append(balls[id].model.resource_path)
	var shared: Array[String] = ["res://scenes/items/fireball.tscn", "res://scenes/items/spark.tscn", "res://scenes/items/frostbolt.tscn"]
	t.check("each staff shoots a model of its own, none a scroll's", models.size() == 4 and models.all(func(path: String) -> bool: return not path in shared), models)
	t.check("and flashes at the hand when it does", balls.values().all(func(ball: ProjectileData) -> bool: return ball.flash), "")
	var frost: ProjectileData = balls["frost_staff"]
	t.check("frost explodes like fire, but white", frost.explosion_radius > 0.0 and frost.colors.size() == 3 and frost.colors[0] == Color.WHITE
		and balls["staff"].colors.is_empty(), frost.colors)
	var arcane: ProjectileData = balls["arcane_staff"]
	t.check("storm only hits; arcane makes a small shockwave", balls["storm_staff"].explosion_radius == 0.0 and balls["storm_staff"].knockback == 0.0
		and arcane.shockwave and arcane.explosion_radius > 0.0 and arcane.explosion_radius < frost.explosion_radius, arcane.explosion_radius)
	t.check("fire throws hardest; frost and arcane keep theirs", balls["staff"].knockback > arcane.knockback and arcane.knockback == 10.0 and frost.knockback == 6.0,
		[balls["staff"].knockback, arcane.knockback, frost.knockback])
	var chains: Array[int] = []
	for id: String in ["storm_staff", "storm_wand", "storm_tome"]:
		chains.append((ItemTests.load_item(id) as WeaponData).primary.chain_count)
	t.check("the Storm Staff jumps to two more enemies, wand and tome to one", chains == [2, 1, 1], chains)
	var material: ShaderMaterial = ShaderMaterial.new()
	Explosion.tint(material, frost.colors)
	t.check("an explosion takes the colours of its shot", material.get_shader_parameter(&"hot_color") == frost.colors[0] and material.get_shader_parameter(&"smoke_color") == frost.colors[2], material.get_shader_parameter(&"hot_color"))


func _test_chain_arc() -> void:
	await _as(&"caster", 1)
	var first: Node3D = _add_dummy(Vector3(0.0, 0.0, -5.0))
	var second: Node3D = _add_dummy(Vector3(2.0, 0.0, -5.0))
	await t.step(2)
	var hit: Hit = Hit.make(10.0, DamageType.Kind.LIGHTNING, SPOT, player)
	hit.chain_count = 1
	hit.chain_radius = 5.0
	hit.chain_share = 0.5
	Stats.find_in(first).take_hit(hit)
	var arcs: Array[Node] = first.get_parent().get_children().filter(func(node: Node) -> bool: return node is LightningArc)
	t.check("lightning jumps to the enemy beside, and a bolt shows it", Stats.find_in(second).health < 100.0 and arcs.size() == 1, [Stats.find_in(second).health, arcs.size()])
	await t.step(30)
	var gone: bool = true
	for arc: Variant in arcs:
		gone = gone and not is_instance_valid(arc)
	t.check("the bolt is gone soon after", gone, "")
	first.queue_free()
	second.queue_free()
	await t.step(2)


func _test_arcane_scaling() -> void:
	var higher: Array[bool] = []
	for kind: String in ["staff", "wand", "tome"]:
		var arcane: WeaponData = ItemTests.load_item("arcane_" + kind) as WeaponData
		var fire: WeaponData = ItemTests.load_item("staff" if kind == "staff" else "fire_" + kind) as WeaponData
		higher.append(arcane.scaling.viscosity > fire.scaling.viscosity * 1.25)
	t.check("arcane staff, wand and tome grow more with Viscosity than the others", higher == [true, true, true], higher)


func _test_tome_follows_view() -> void:
	await _as(&"caster", 1)
	var dummy: Node3D = _add_dummy(Vector3(0.0, 0.0, -2.0))
	await t.step(2)
	items.wear("arcane_tome")
	player.stats.gloop_regen = 0.0
	var stats: Stats = Stats.find_in(dummy)
	var sounds: PlayerSounds = player.get_node("Sounds") as PlayerSounds
	var steep: Vector3 = Vector3(0.0, 0.9, -0.44).normalized()
	# A wall right in front turns the crosshair's direction up, while the view stays level.
	t.input.look = steep
	t.input.view = InputFrame.DEFAULT_LOOK
	t.input.attack = true
	await t.step(40)
	var heard: bool = sounds.is_stream_heard()
	t.input.attack = false
	await t.step(30)
	var level: float = 100.0 - stats.health
	var stopped: bool = not sounds.is_stream_heard()
	stats.reset()
	t.input.look = InputFrame.DEFAULT_LOOK
	t.input.view = steep
	t.input.attack = true
	await t.step(40)
	t.input.attack = false
	await t.step(30)
	t.check("a tome's cone follows the view, not the crosshair", level > 0.0 and stats.health == 100.0, [level, stats.health])
	t.check("its stream is heard while it pours, and not after", heard and stopped, [heard, stopped])
	t.input.release_all()
	dummy.queue_free()
	items.clear()
	await t.step(2)


func _test_view_in_frames() -> void:
	var sent: InputFrame = InputFrame.new()
	sent.view = Vector3.RIGHT
	var back: InputFrame = InputFrame.from_dict(sent.to_dict())
	var broken: InputFrame = InputFrame.from_dict({"view": Vector3(INF, 0.0, 0.0)})
	var long: InputFrame = InputFrame.from_dict({"view": Vector3(0.0, 3.0, 0.0)})
	t.check("the view travels in a frame and comes back checked: finite, length 1, else the default", back.view == Vector3.RIGHT
		and broken.view == InputFrame.DEFAULT_LOOK and long.view.is_equal_approx(Vector3.UP) and InputFrame.from_dict({}).view == InputFrame.DEFAULT_LOOK, [back.view, broken.view, long.view])


func _test_tome_card() -> void:
	var card: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("arcane_tome")), player)
	var costs: Array = card.moves.map(func(move: ItemCard.Move) -> String: return ItemCardView.gloop_text(move))
	t.check("a tome's card says what it drains each second", "9/s" in costs, costs)


func _test_hotbar_refusals() -> void:
	await _as(&"caster", 1)
	player.hotbar.reset()
	var refusals: Array[int] = [0]
	var count: Callable = func() -> void: refusals[0] += 1
	player.hotbar.refused.connect(count)
	var scroll: ItemInstance = items.give("scroll_of_fireball", 0)
	player.inventory.apply(InventoryCommand.to_slot(scroll, Equipment.Slot.CONSUMABLE_1))
	var jelly: ItemInstance = items.give("red_jelly", 2)
	player.inventory.apply(InventoryCommand.to_slot(jelly, Equipment.Slot.CONSUMABLE_2))
	for slot: int in [0, 1]:
		t.input.use = [slot]
		await t.step(2)
		t.input.use = []
		await t.step(2)
	player.hotbar.refused.disconnect(count)
	t.check("a spell's key and a jelly at full health are refused, with the deny sound", refusals[0] == 2 and (player.get_node("Sounds") as PlayerSounds).deny != null, refusals[0])
	items.clear()


func _test_status_effects() -> void:
	await _as(&"assassin", 1)
	var dummy: Node3D = _add_dummy(Vector3(0.0, 0.0, -3.0))
	await t.step(2)
	var effects: StatusEffects = dummy.get_node("StatusEffects") as StatusEffects
	var statuses: Statuses = Statuses.find_in(dummy)
	var seen: Array[String] = []
	for id: String in ["burning", "poisoned", "stunned", "slowed"]:
		statuses.apply(load("res://resources/statuses/%s.tres" % id) as StatusData)
		await t.step(2)
		seen.append(str(effects.shown()))
		statuses.clear()
	await t.step(2)
	var wanted: Array[String] = [str([true, false, false, false]), str([false, true, false, false]), str([false, false, true, false]), str([false, false, false, true])]
	t.check("embers for burning, skulls for poison, stars for a stun, swirls for slowness", seen == wanted and str(effects.shown()) == str([false, false, false, false]), seen)
	t.check("players show them too", player.get_node_or_null("StatusEffects") is StatusEffects, "")
	dummy.queue_free()
	await t.step(2)


func _test_wands_aim() -> void:
	await _as(&"caster", 1)
	var directions: Array[Vector3] = []
	var record: Callable = func(projectile: Projectile) -> void: directions.append(projectile.velocity.normalized())
	player.combat.projectile_launched.connect(record)
	# Something close under the crosshair: the way to it from a hand runs off to the side.
	var aside: Vector3 = Vector3(0.6, 0.0, -0.8).normalized()
	for id: String in ["fire_wand", "staff"]:
		items.clear()
		items.wear(id)
		await t.step(2)
		t.input.look = aside
		t.input.view = InputFrame.DEFAULT_LOOK
		t.input.attack = true
		await t.step(2)
		t.input.attack = false
		await t.step_until(func() -> bool: return player.combat.current == null, 120)
	player.combat.projectile_launched.disconnect(record)
	t.input.release_all()
	t.check("a wand's bolt flies to the point under the crosshair, like a staff's", directions.size() == 2
		and directions[0].is_equal_approx(aside) and directions[1].is_equal_approx(aside), directions)
	items.clear()
	await t.step(2)


# --- Stage 3 ---

func _add_scene(scene: PackedScene, offset: Vector3) -> Node3D:
	var made: Node3D = scene.instantiate() as Node3D
	made.position = SPOT + offset
	player.get_parent().add_child(made)
	made.reset_physics_interpolation()
	return made


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _test_skeleton() -> void:
	await _as(&"assassin", 1)
	var post: Vector3 = SPOT + Vector3(0.0, 0.05, -8.0)
	var skeleton: Enemy = _add_scene(SKELETON, post - SPOT) as Enemy
	await t.step(60)
	var walked: float = skeleton.global_position.z - post.z
	await t.step(150)
	t.check("a skeleton walks up to players it sees and hits them", walked > 2.0 and player.stats.health < player.stats.total_max_health(), [walked, player.stats.health])
	t.check("its kills count as skeletons, and it is back 15 s after going down", skeleton.record_name == "Skeleton" and is_equal_approx(skeleton.recover_time, 15.0), skeleton.record_name)
	await t.place(SPOT + Vector3(40.0, 0.0, 0.0))
	var stats: Stats = Stats.find_in(skeleton)
	skeleton.recover_time = 1.0
	stats.take_damage(1000.0)
	await t.step(30)
	var was_down: bool = stats.is_dead()
	await t.step(60)
	t.check("it comes back at its place", was_down and not stats.is_dead() and _flat_distance(skeleton.global_position, post) < 0.5, [was_down, skeleton.global_position])
	skeleton.queue_free()
	player.stats.reset()
	await t.step(2)


func _test_archer() -> void:
	await _as(&"assassin", 1)
	var archer: SkeletonArcher = _add_scene(ARCHER, Vector3(0.0, 0.05, -4.0)) as SkeletonArcher
	await t.step(90)
	var backed: float = _flat_distance(archer.global_position, player.global_position)
	await t.step(150)
	t.check("an archer backs away from players who come close", backed > archer.near - 0.5, backed)
	t.check("and shoots arrows at them from there", player.stats.health < player.stats.total_max_health(), player.stats.health)
	archer.global_position = SPOT + Vector3(0.0, 0.05, -15.0)
	archer.reset_physics_interpolation()
	await t.step(90)
	var nearer: float = _flat_distance(archer.global_position, player.global_position)
	t.check("and comes nearer to those far away", nearer < 13.0, nearer)
	archer.queue_free()
	player.stats.reset()
	await t.step(2)


func _test_bull_charge() -> void:
	await _as(&"assassin", 1)
	var bull: SkeletonBull = _add_scene(BULL, Vector3(0.0, 0.05, -8.0)) as SkeletonBull
	var phases: Array[int] = []
	var thrown: float = 0.0
	for i: int in 150:
		await t.step(1)
		if not bull.phase in phases:
			phases.append(bull.phase)
		thrown = maxf(thrown, Vector2(player.velocity.x, player.velocity.z).length())
	t.check("the bull paws the ground, then charges; its charge hurts and throws", SkeletonBull.Phase.PAW in phases and SkeletonBull.Phase.CHARGE in phases
		and player.stats.health < player.stats.total_max_health() and thrown > 8.0, [phases, player.stats.health, thrown])
	bull.queue_free()
	player.stats.reset()
	await t.step(2)


func _test_bull_walls() -> void:
	await _as(&"assassin", 1)
	_add_block(Vector3(8.0, 3.0, 0.6), SPOT + Vector3(0.0, 0.0, 4.0))
	var bull: SkeletonBull = _add_scene(BULL, Vector3(0.0, 0.05, -8.0)) as SkeletonBull
	await t.step_until(func() -> bool: return bull.phase == SkeletonBull.Phase.CHARGE, 120)
	# Out of its way: it runs on into the wall.
	await t.place(SPOT + Vector3(9.0, 0.0, 0.0))
	var stunned: bool = await t.step_until(func() -> bool: return Statuses.find_in(bull).is_stunned(), 90)
	await t.step(60)
	t.check("a charge into a wall stuns the bull, for a while", stunned and Statuses.find_in(bull).is_stunned(), stunned)
	bull.queue_free()
	_clear_blocks()
	await _as(&"assassin", 1)
	_add_block(Vector3(6.0, 3.0, 0.6), SPOT + Vector3(0.0, 0.0, 1.2))
	bull = _add_scene(BULL, Vector3(0.0, 0.05, -8.0)) as SkeletonBull
	var hurt: bool = await t.step_until(func() -> bool: return player.statuses.is_stunned(), 180)
	await t.step(2)
	var stars: bool = (player.get_node("StatusEffects") as StatusEffects).shown()[2]
	t.input.attack = true
	await t.step(3)
	t.input.attack = false
	t.check("a player it throws into a wall is stunned, with stars, and cannot attack", hurt and stars and player.combat.current == null, [hurt, stars])
	bull.queue_free()
	_clear_blocks()
	player.stats.reset()
	player.statuses.clear()
	await t.step(2)


func _test_graveyard() -> void:
	var graveyard: Node = (load(GRAVEYARD) as PackedScene).instantiate()
	var dungeon: DungeonLayout = graveyard.get_node("Dungeon") as DungeonLayout
	var kinds: Array[String] = []
	for scene: PackedScene in dungeon.pool:
		var made: Enemy = scene.instantiate() as Enemy
		kinds.append(made.record_name)
		made.free()
	var door: TeleportDoor = graveyard.get_node("EstateDoor") as TeleportDoor
	var spawn: Node3D = graveyard.get_node("Spawn") as Node3D
	t.check("the Haunted Graveyard rolls skeletons, archers, bulls, casters and brutes", kinds == ["Skeleton", "Skeleton Archer", "Skeleton Bull", "Skeleton Caster", "Skeleton Brute"], kinds)
	t.check("players start by a door back to the estate", door.destination == "res://scenes/maps/estate.tscn" and door.position.distance_to(spawn.position) < 8.0
		and graveyard.get_node_or_null("Shell") is GameShell, door.destination)
	graveyard.free()
	var estate: Node = (load("res://scenes/maps/estate.tscn") as PackedScene).instantiate()
	var beside: TeleportDoor = estate.get_node_or_null("Castle/Rooms/GateHall/GraveyardDoor") as TeleportDoor
	t.check("the estate's Gate Hall has a portal to the Haunted Graveyard", beside != null and beside.destination == GRAVEYARD
		and beside.sign_text == "Haunted Graveyard", "")
	estate.free()
	var test_map: Node = t.map
	t.check("the strawman and the Big Ooze are gone", test_map.get_node_or_null("Strawman") == null and test_map.get_node_or_null("BigOoze") == null
		and not ResourceLoader.exists("res://scenes/enemies/strawman.tscn") and not ResourceLoader.exists("res://scenes/enemies/big_ooze.tscn"), "")


# --- Stage 3, second part ---

func _test_chase_and_aggro() -> void:
	await _as(&"assassin", 1)
	var skeleton: Enemy = _add_scene(SKELETON, Vector3(0.0, 0.05, -6.0)) as Enemy
	await t.step(20)
	# Out of sight, but within the leash: it keeps after the player for a while.
	await t.place(SPOT + Vector3(18.0, 0.0, 0.0))
	var start: float = _flat_distance(skeleton.global_position, player.global_position)
	await t.step(60)
	var after: float = _flat_distance(skeleton.global_position, player.global_position)
	t.check("a skeleton keeps after a player it lost sight of", after < start - 2.0, [start, after])
	skeleton.queue_free()
	await t.step(2)
	await t.place(SPOT)
	var far: Enemy = _add_scene(SKELETON, Vector3(0.0, 0.05, -20.0)) as Enemy
	await t.step(5)
	t.check("one too far to see finds nobody", far._find_target() == null, far._find_target())
	Stats.find_in(far).take_hit(Hit.make(1.0, DamageType.Kind.PHYSICAL, SPOT, player))
	t.check("until that player hurts it", far._find_target() == player, far._find_target())
	far.queue_free()
	await t.step(2)


func _test_skeleton_numbers() -> void:
	var sword: Enemy = SKELETON.instantiate() as Enemy
	var archer: Enemy = ARCHER.instantiate() as Enemy
	var bull: SkeletonBull = BULL.instantiate() as SkeletonBull
	t.check("skeletons are faster and hit harder, and strike sooner", sword.speed >= 4.5 and sword.damage >= 15.0 and sword.windup <= 0.25
		and archer.speed >= 4.0 and archer.damage >= 13.0 and bull.speed >= 4.0 and bull.charge_damage >= 22.0, [sword.speed, sword.damage])
	t.check("and a hit that began still lands half a reach further", sword.strike_reach >= 1.5, sword.strike_reach)
	var caps: Array[int] = []
	for enemy: Node in [sword, archer, bull]:
		caps.append((enemy.get_node("LootDropper") as LootDropper).highest_tier)
	t.check("skeletons drop up to E, the bull up to D, and the bull no oozes any more", caps == [1, 1, 2] and bull.get_node_or_null("OozeDropper") == null, caps)
	for enemy: Node in [sword, archer, bull]:
		enemy.free()
	var table: LootTable = load("res://resources/loot/dummy_loot.tres") as LootTable
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7
	var highest: int = 0
	for i: int in 300:
		for item: ItemInstance in table.roll(random, 2.0, 50.0, 1):
			highest = maxi(highest, item.quality.rank)
	t.check("a capped roll never drops above its tier, however lucky", highest == 1, highest)


func _test_bones() -> void:
	await _as(&"assassin", 1)
	await t.place(SPOT + Vector3(40.0, 0.0, 0.0))
	var skeleton: Enemy = _add_scene(SKELETON, Vector3(0.0, 0.05, -8.0)) as Enemy
	var animator: SkeletonAnimator = skeleton.get_node("Animator") as SkeletonAnimator
	await t.step(5)
	var layer: int = skeleton.collision_layer
	skeleton.recover_time = 2.0
	Stats.find_in(skeleton).take_damage(1000.0)
	await t.step(5)
	t.check("a skeleton that goes down falls into a pile of bones, which shots pass through", animator.is_lying() and skeleton.collision_layer == 0, skeleton.collision_layer)
	await t.step(130 + ceili(skeleton.rise_time * 60.0) + 2)
	t.check("and stands up whole when it is back, out of the ground", not animator.is_lying() and skeleton.collision_layer == layer, skeleton.collision_layer)
	skeleton.respawns = false
	Stats.find_in(skeleton).take_damage(1000.0)
	await t.step(130)
	t.check("one that does not come back is gone", not is_instance_valid(skeleton), "")
	await t.step(2)


func _test_armor_halved() -> void:
	var values: ItemValues = ItemValues.get_values()
	var vest: ItemData = ItemTests.load_item("bark_vest")
	var barrel: ItemData = ItemTests.load_item("tin_barrel")
	t.check("armor costs two points, so items give half as much", values.points[&"max_armor"] == 2.0 and vest.bonuses.max_armor == 15.0
		and barrel.bonuses.max_armor + barrel.secondary.max_armor == 35.0, [vest.bonuses.max_armor, barrel.bonuses.max_armor])


func _test_portals() -> void:
	var estate: Node = (load("res://scenes/maps/estate.tscn") as PackedScene).instantiate()
	var graveyard: TeleportDoor = estate.get_node("Castle/Rooms/GateHall/GraveyardDoor") as TeleportDoor
	var testing: TeleportDoor = t.map.get_node("EstateDoor") as TeleportDoor
	t.check("the graveyard's portal says its challenge: F, for levels 1 to 3", graveyard.challenge == 0 and graveyard.levels == Vector2i(1, 3)
		and graveyard.rating_text() == "Challenge F, levels 1-3" and testing.rating_text().is_empty(), graveyard.rating_text())
	t.check("a portal is a swirl, without a stone frame", graveyard.get_node_or_null("Swirl") is MeshInstance3D and graveyard.get_node_or_null("PillarLeft") == null, "")
	estate.free()


func _test_new_stats() -> void:
	var stats: Stats = Stats.new()
	var bonuses: StatBonuses = StatBonuses.new()
	bonuses.healing_taken = -0.5
	stats.set_bonuses(bonuses)
	stats.health = 40.0
	stats.heal(20.0)
	t.check("less healing received heals less", is_equal_approx(stats.health, 50.0), stats.health)
	stats.free()
	await _as(&"caster", 1)
	var dummy: Node3D = _add_dummy(Vector3(0.0, 0.0, -3.0))
	await t.step(2)
	var thief: StatBonuses = StatBonuses.new()
	thief.magic_lifesteal = 0.5
	player.stats.set_bonuses(thief)
	player.stats.health = 30.0
	Stats.find_in(dummy).take_hit(Hit.make(20.0, DamageType.Kind.ARCANE, SPOT, player))
	var after_magic: float = player.stats.health
	Stats.find_in(dummy).take_hit(Hit.make(20.0, DamageType.Kind.PHYSICAL, SPOT, player))
	t.check("magic lifesteal heals by half of the magic damage dealt, not physical", is_equal_approx(after_magic, 40.0) and is_equal_approx(player.stats.health, 40.0), [after_magic, player.stats.health])
	player.refresh_stats()
	dummy.queue_free()
	var phylactery: ItemData = ItemTests.load_item("budget_phylactery")
	var made: ItemInstance = ItemInstance.create(phylactery, ItemQuality.lowest())
	var card: ItemCard = ItemCard.of(made, player)
	var downside: ItemCard.Row = card.row("Healing received")
	t.check("the Budget Phylactery heals you less, for a lot of armor and some magic damage, and steals no life", phylactery.kind == ItemData.Kind.ACCESSORY
		and made.bonuses().max_armor > 15.0 and made.bonuses().magic_damage > 0.1 and made.bonuses().magic_lifesteal == 0.0
		and downside != null and downside.value.begins_with("-"), [made.bonuses().max_armor, downside.value if downside != null else ""])
	t.check("a drawback is worth negative points, so it buys more of the rest", ItemValues.get_values().points_of(phylactery.bonuses) < ItemValues.get_values().points_of(phylactery.bonuses, ItemValues.Part.FLAT), "")
	var boss_items: Array[String] = []
	for id: String in ["budget_phylactery", "scroll_of_skulls", "bone_crusher"]:
		var data: ItemData = ItemTests.load_item(id)
		var at_f: ItemInstance = ItemInstance.create(data, ItemQuality.lowest())
		if data.category == ItemData.Category.RELIC and data.boss_tier != null and data.boss_tier.label == "C" and at_f.quality == data.boss_tier:
			boss_items.append(id)
	t.check("the boss's own items are relics at C, whatever makes them, with a wobbling frame", boss_items.size() == 3 and ItemFrame.wobbling(Rect2(0, 0, 24, 24), 0.0).size() > 20, boss_items)
	var crusher: WeaponData = ItemTests.load_item("bone_crusher") as WeaponData
	t.check("the Bone Crusher: a greathammer of bones with a patterned skin", crusher.primitive.resource_path.ends_with("greathammer.tres") and crusher.skin != null
		and crusher.skin.versions.size() >= 3, crusher.display_name)
	var scroll: ConsumableData = ItemTests.load_item("scroll_of_skulls") as ConsumableData
	var throw: AttackData = (scroll.spell as PrimeAttackSpell).attack
	t.check("the Scroll of Skulls lets loose three homing skulls", throw.projectile_count == 3 and throw.projectile.homing > 0.0 and throw.projectile.explosion_radius > 0.0, throw.projectile_count)
	await t.step(2)


func _test_homing() -> void:
	await _as(&"caster", 1)
	var dummy: Node3D = _add_dummy(Vector3(4.0, 0.0, -6.0))
	await t.step(2)
	var from: Vector3 = SPOT + Vector3(0.0, 1.0, 0.0)
	var skull: ProjectileData = load("res://resources/projectiles/flaming_skull.tres") as ProjectileData
	# Shot straight ahead, past the dummy to the right; it turns and finds it.
	Projectile.launch(player.get_parent(), skull, from, from, Vector3.FORWARD, player, Hit.make(10.0, DamageType.Kind.FIRE, from, player))
	await t.step(120)
	t.check("a homing skull turns to the nearest enemy and bursts on it", Stats.find_in(dummy).health < 100.0, Stats.find_in(dummy).health)
	dummy.queue_free()
	await t.step(2)
	dummy = _add_dummy(Vector3(4.0, 0.0, -6.0))
	var other: Node3D = _add_dummy(Vector3(-4.0, 0.0, -10.0))
	await t.step(2)
	var chaser: Projectile = Projectile.launch(player.get_parent(), skull, from, from, Vector3.FORWARD, player, Hit.make(10.0, DamageType.Kind.FIRE, from, player))
	await t.step(3)
	var chased: bool = chaser._target == dummy
	dummy.free()
	await t.step(160)
	t.check("and to the next one when that is suddenly gone", chased and Stats.find_in(other).health < 100.0, Stats.find_in(other).health)
	other.queue_free()
	await t.step(2)


func _test_necromancer() -> void:
	await _as(&"tank", 3)
	player.stats.health_regen = 0.0
	var necro: Necromancer = _add_scene(NECROMANCER, Vector3(0.0, 0.05, -9.0)) as Necromancer
	t.check("the Novice Necromancer is a boss that does not come back", necro.is_in_group(Records.BOSS_GROUP) and not necro.respawns
		and necro.record_name == "Novice Necromancer", necro.record_name)
	necro._cooldowns = {Necromancer.Action.BOLT: 0.0, Necromancer.Action.SKULLS: 99.0, Necromancer.Action.SUMMON: 99.0, Necromancer.Action.FIREBALL: 99.0}
	var burned: bool = await t.step_until(func() -> bool: return player.statuses.has(&"burning"), 120)
	t.check("its green bolt sets its target burning", burned, "")
	player.stats.reset()
	player.statuses.clear()
	necro._cooldowns = {Necromancer.Action.BOLT: 99.0, Necromancer.Action.SKULLS: 0.0, Necromancer.Action.SUMMON: 99.0, Necromancer.Action.FIREBALL: 99.0}
	var skulls: int = 0
	for i: int in 70:
		await t.step(1)
		skulls = maxi(skulls, player.get_parent().get_children().filter(func(node: Node) -> bool: return node is Projectile and (node as Projectile).data.homing > 0.0).size())
	t.check("it lets loose three homing skulls", skulls == 3, skulls)
	necro._cooldowns = {Necromancer.Action.BOLT: 99.0, Necromancer.Action.SKULLS: 99.0, Necromancer.Action.SUMMON: 0.0, Necromancer.Action.FIREBALL: 99.0}
	await t.step_until(func() -> bool: return necro.minions().size() == 3, 120)
	var raised: Array[Enemy] = necro.minions()
	t.check("and raises three skeletons that drop nothing and do not come back", raised.size() == 3
		and raised.all(func(skeleton: Enemy) -> bool: return not skeleton.respawns and skeleton.get_node_or_null("LootDropper") == null and skeleton.get_node_or_null("SpoonDropper") == null), raised.size())
	var rares: LootDropper = necro.get_node("RareDropper") as LootDropper
	var names: Array[StringName] = []
	for entry: LootEntry in rares.table.entries:
		names.append(entry.item.id)
	var weights: Array[float] = []
	for entry: LootEntry in rares.table.entries:
		weights.append(entry.weight)
	t.check("it drops oozes, gear up to D, and rarely its own items, the Bone Crusher rarest", necro.get_node("OozeDropper") != null
		and (necro.get_node("LootDropper") as LootDropper).highest_tier == 2 and names == [&"budget_phylactery", &"scroll_of_skulls", &"bone_crusher", &"cursed_finger"]
		and weights[2] < weights[0] and weights[2] < weights[1], names)
	# Seeds that drop something with the tests' drop seed; each its own, or all three roll alike.
	for i: int in 3:
		(necro.get_node(["LootDropper", "OozeDropper", "RareDropper"][i]) as LootDropper).random_seed = 12 + i
	Stats.find_in(necro).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	await t.step(3)
	t.check("when it falls, its skeletons crumble", raised.all(func(skeleton: Enemy) -> bool: return not is_instance_valid(skeleton) or skeleton.is_down()), "")
	var chests: Array[Node] = player.get_parent().get_children().filter(func(node: Node) -> bool: return node is LootChest)
	var chest: LootChest = chests[0] as LootChest if chests.size() == 1 else null
	t.check("and its loot lies in one chest, glowing like its best item", chest != null and chest.items.size() >= 1 and chest.best_quality() != null
		and chest.get_children().any(func(node: Node) -> bool: return node is LootLight), chests.size())
	if chest != null:
		var before: int = player.get_parent().get_children().filter(func(node: Node) -> bool: return node is WorldItem).size()
		var held: int = chest.items.size()
		chest.open()
		await t.step(2)
		var after: int = player.get_parent().get_children().filter(func(node: Node) -> bool: return node is WorldItem).size()
		t.check("opened, it spills them out and is done", after - before == held and chest.is_open and not chest.is_in_group(Interactable.GROUP), [after - before, held])
		chest.queue_free()
		for node: Node in player.get_parent().get_children():
			if node is WorldItem:
				node.queue_free()
	await t.step(2)
	player.stats.reset()
	player.statuses.clear()
	player.refresh_stats()


func _test_encounter() -> void:
	await _as(&"assassin", 1)
	var group: Node3D = Node3D.new()
	player.get_parent().add_child(group)
	var watched: Array[Node3D] = []
	for i: int in 2:
		var dummy: Node3D = DUMMY.instantiate() as Node3D
		dummy.position = SPOT + Vector3(-2.0 + i * 4.0, 0.0, -4.0)
		group.add_child(dummy)
		Stats.find_in(dummy).undying = false
		watched.append(dummy)
	var encounter: BossEncounter = BossEncounter.new()
	encounter.boss_scene = NECROMANCER
	encounter.kills_needed = 2
	encounter.watched = group
	encounter.position = SPOT + Vector3(0.0, 0.05, -14.0)
	player.get_parent().add_child(encounter)
	await t.step(2)
	Stats.find_in(watched[0]).take_damage(1000.0)
	var wisps: Array[Node] = player.get_parent().get_children().filter(func(node: Node) -> bool: return node is Wisp)
	t.check("a fallen enemy sends a wisp to the door, which counts when it arrives", wisps.size() == 1 and encounter.kills == 0, [wisps.size(), encounter.kills])
	await t.step_until(func() -> bool: return encounter.kills == 1, 240)
	t.check("a boss waits for enough wisps", encounter.boss == null and encounter.kills == 1, encounter.kills)
	Stats.find_in(watched[1]).take_damage(1000.0)
	await t.step_until(func() -> bool: return encounter.boss != null, 400)
	var boss: Enemy = encounter.boss
	t.check("then it rises", boss != null and boss.is_inside_tree(), "")
	var bar: BossBar = player.get_parent().get_node("Hud/BossBar") as BossBar
	t.check("and its health shows at the top of the screen", bar.shown_boss() == boss, bar.shown_boss())
	Stats.find_in(boss).take_damage(100000.0)
	await t.step(2)
	var portal: TeleportDoor = encounter.portal
	t.check("and when it falls, a portal home opens beside where it fell", portal != null and portal.destination == "res://scenes/maps/estate.tscn"
		and _flat_distance(portal.global_position, boss.global_position) < 3.5, portal)
	Stats.find_in(watched[0]).reset()
	Stats.find_in(watched[0]).take_damage(1000.0)
	await t.step(2)
	t.check("once per visit", encounter.boss == boss and encounter.is_done and bar.shown_boss() == null, "")
	group.queue_free()
	encounter.queue_free()
	if is_instance_valid(portal):
		portal.queue_free()
	await t.step(2)


# --- Stage 4 ---

func _test_tallies() -> void:
	await _as(&"assassin", 1)
	player.records.reset()
	var skeleton: Enemy = _add_scene(SKELETON, Vector3(0.0, 0.05, -20.0)) as Enemy
	var dummy: Node3D = _add_dummy(Vector3(3.0, 0.0, -4.0))
	await t.step(3)
	Stats.find_in(skeleton).take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	var dropper: LootDropper = dummy.get_node("LootDropper") as LootDropper
	dropper.table = (load("res://resources/loot/dummy_loot.tres") as LootTable).duplicate() as LootTable
	dropper.table.amount = 6.0
	Stats.find_in(dummy).undying = false
	Stats.find_in(dummy).take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	await t.step(2)
	var gear: int = 0
	for rank: int in player.records.drops:
		gear += player.records.drops[rank]
	var dropped: int = player.get_parent().get_children().filter(func(node: Node) -> bool: return node is WorldItem).size()
	t.check("kills are counted by kind", player.records.kills.get("Skeleton", 0) == 1, player.records.kills)
	t.check("and what dropped for the character, gear by tier and consumables apart", gear + player.records.consumables_dropped == dropped and dropped >= 6, [gear, player.records.consumables_dropped, dropped])
	for node: Node in player.get_parent().get_children():
		if node is WorldItem:
			node.queue_free()
	skeleton.queue_free()
	dummy.queue_free()
	await t.step(2)


func _test_tallies_saved() -> void:
	player.records.kills = {"Skeleton": 4, "Pot": 2}
	player.records.drops = {0: 5, 3: 1}
	player.records.consumables_dropped = 3
	var save: CharacterSave = CharacterSave.from_dict(JSON.parse_string(JSON.stringify(CharacterSave.dict_of(player))) as Dictionary)
	t.check("kills and drops come back from a save", save.kills == {"Skeleton": 4, "Pot": 2} and save.drops == {0: 5, 3: 1} and save.consumables_dropped == 3, [save.kills, save.drops])
	var many: Dictionary = {}
	for i: int in 50:
		many["Kind %d" % i] = 1
	many["x".repeat(60)] = 9
	var hostile: CharacterSave = CharacterSave.from_dict({"class": "assassin", "records": {
		"kills": {"Skeleton": -5, "Bull": "lots"},
		"drops": {"0": 2, "99": 7, "-1": 3, "C": 1, "13": -4},
		"consumables_dropped": -2,
	}})
	var crowded: CharacterSave = CharacterSave.from_dict({"class": "assassin", "records": {"kills": many}})
	t.check("and a hostile file is cleaned: counts from 0, known tiers only, few short kinds", hostile.kills == {"Skeleton": 0, "Bull": 0}
		and hostile.drops == {0: 2, 13: 0} and hostile.consumables_dropped == 0 and crowded.kills.size() == CharacterSave.MAX_KINDS
		and not crowded.kills.has("x".repeat(60)), [hostile.kills, hostile.drops, crowded.kills.size()])
	player.records.reset()


func _test_character_page() -> void:
	await _as(&"tank", 12)
	var action: ClassAction = player.character_class.action
	t.check("the Character page tells what the class action becomes, and when", CharacterPage.milestone_text(player, 0) == "reached"
		and CharacterPage.milestone_text(player, 1) == "in 8 levels", [CharacterPage.milestone_text(player, 0), CharacterPage.milestone_text(player, 1)])
	var described: bool = true
	for definition: CharacterClass in ClassRegistry.all():
		described = described and definition.action.upgrade_descriptions.size() == 2 and definition.action.upgrade_names.size() == 2
	t.check("every class action says what its upgrades do", described and action.upgrade_descriptions[1].contains("landing"), "")
	var screen: InventoryScreen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	var panel: InventoryPanel = screen.get_node("Panel") as InventoryPanel
	screen.set_open(true)
	await t.step(40)
	panel._mouse = panel.origin() + InventoryPanel.TAB_RECTS[InventoryPanel.Tab.CHARACTER].get_center()
	var switched: bool = panel._click_tab() and panel.tab == InventoryPanel.Tab.CHARACTER
	panel._mouse = panel.origin() + Vector2(InventoryPanel.BAG_POSITION) + Vector2(5.0, 5.0)
	t.check("its bookmark opens the Character page, where no item is under the mouse", switched and panel.hovered_item() == null, panel.tab)
	screen.set_open(false)
	await t.step(2)
	screen.set_open(true)
	await t.step(5)
	t.check("the inventory opens on the page shown last", panel.tab == InventoryPanel.Tab.CHARACTER, panel.tab)
	panel._mouse = panel.origin() + InventoryPanel.TAB_RECTS[InventoryPanel.Tab.GEAR].get_center()
	panel._click_tab()
	screen.set_open(false)
	await t.step(2)


# --- After stage 4 ---

func _attacks_in(ticks: int) -> int:
	var count: Array[int] = [0]
	var listen: Callable = func(_hand: CombatController.Hand, _attack: AttackData) -> void: count[0] += 1
	player.combat.attack_started.connect(listen)
	t.input.attack = true
	await t.step(ticks)
	t.input.attack = false
	await t.step_until(func() -> bool: return player.combat.current == null, 120)
	player.combat.attack_started.disconnect(listen)
	return count[0]


func _test_dual_wield() -> void:
	await _as(&"assassin", 1)
	items.wear("dagger")
	await t.step(2)
	var single: int = await _attacks_in(300)
	items.wear("dagger", Equipment.Slot.WEAPON_LEFT)
	await t.step(2)
	var both: int = await _attacks_in(300)
	t.check("two weapons attack half again as often, taking turns", player.combat.is_dual_wielding() and absf(float(both) / single - 1.5) < 0.2, [single, both])
	items.clear()
	items.wear("short_sword")
	items.wear("shield")
	await t.step(2)
	t.check("a shield is no second weapon", not player.combat.is_dual_wielding(), "")
	items.clear()
	await t.step(2)


func _test_skulls_lose_invisible() -> void:
	await _as(&"assassin", 1)
	player.stats.health_regen = 0.0
	var caster: Enemy = _add_scene(SKELETON, Vector3(0.0, 0.05, -30.0)) as Enemy
	await t.step(2)
	player.statuses.apply(load("res://resources/statuses/cloaked.tres") as StatusData)
	var from: Vector3 = SPOT + Vector3(-3.0, 1.0, -4.0)
	var skull: ProjectileData = load("res://resources/projectiles/flaming_skull.tres") as ProjectileData
	# Flying past the player: it would turn to them if they could be seen.
	Projectile.launch(player.get_parent(), skull, from, from, Vector3.LEFT, caster, Hit.make(10.0, DamageType.Kind.FIRE, from, caster))
	await t.step(90)
	t.check("homing skulls do not find invisible players", player.stats.health == player.stats.total_max_health(), player.stats.health)
	player.statuses.clear()
	player.refresh_stats()
	caster.queue_free()
	await t.step(2)


func _test_new_character_goes_home() -> void:
	var slots: CharacterSlots = player.get_parent().get_node("CharacterSlots") as CharacterSlots
	slots.home_map = "res://scenes/maps/estate.tscn"
	Travel.dry_run = true
	Travel.last_destination = ""
	slots._creating = 0
	slots._on_class_picked(&"assassin")
	await t.step(3)
	Travel.dry_run = false
	slots.home_map = ""
	t.check("a character made outside the estate goes on there", Travel.last_destination == "res://scenes/maps/estate.tscn", Travel.last_destination)
	slots.active = -1
	TestRunner.clear_saves()


func _test_phylactery_orb() -> void:
	var model: Node3D = (load("res://scenes/items/budget_phylactery.tscn") as PackedScene).instantiate() as Node3D
	var orb: MeshInstance3D = model.get_child(0) as MeshInstance3D
	t.check("the phylactery is an orb in the colour of the green flames", orb != null and orb.mesh is SphereMesh
		and (orb.mesh as SphereMesh).material == load("res://resources/materials/soul_fire.tres"), "")
	model.free()


# --- The dead forest and ranged falloff ---

## Damage a bullet deals to a dummy [param distance] metres away.
func _shot_at(distance: float) -> float:
	var dummy: Node3D = _add_dummy(Vector3(0.0, 0.0, -distance))
	await t.step(2)
	var dealt: Array[float] = [0.0]
	Stats.find_in(dummy).damaged.connect(func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: dealt[0] += amount)
	var from: Vector3 = SPOT + Vector3(0.0, 1.0, 0.0)
	var aim: Vector3 = (HitQuery.center_of(dummy) - from).normalized()
	Projectile.launch(player.get_parent(), load("res://resources/projectiles/bullet.tres") as ProjectileData, from, from, aim, player,
		Hit.make(10.0, DamageType.Kind.PHYSICAL, from, player))
	await t.step(3)
	dummy.queue_free()
	await t.step(1)
	return dealt[0]


func _test_falloff() -> void:
	await _as(&"ranger", 1)
	var data: ProjectileData = ProjectileData.new()
	t.check("shots deal all their damage to 10 m, less beyond, 60% from 30 m",
		data.falloff_at(5.0) == 1.0 and is_equal_approx(data.falloff_at(20.0), 0.8) and is_equal_approx(data.falloff_at(45.0), 0.6), data.falloff_at(20.0))
	var near: float = await _shot_at(5.0)
	var far: float = await _shot_at(30.0)
	t.check("a gun hits for less from far away", near > 0.0 and absf(far / near - 0.6) < 0.02, [near, far])


func _test_dead_forest() -> void:
	var forest: DeadForest = DeadForest.new()
	forest.trees = 30
	forest.stumps = 5
	forest.logs = 3
	forest.stones = 6
	forest.clearing = 8.0
	forest.edge = 20.0
	forest.position = Vector3(0.0, -300.0, 0.0)
	player.get_parent().add_child(forest)
	var body: StaticBody3D = forest.get_child(0, true) as StaticBody3D
	var shapes: Array[Node] = body.get_children()
	var inside: Array[Node] = shapes.filter(func(shape: Node) -> bool:
		var at: Vector3 = (shape as Node3D).position
		return maxf(absf(at.x), absf(at.z)) < forest.clearing - 1.0 or maxf(absf(at.x), absf(at.z)) > forest.edge + 4.0)
	t.check("the dead forest stands between the clearing and its edge, trunks, stumps, logs and stones solid",
		shapes.size() == 44 and inside.is_empty(), [shapes.size(), inside.size()])
	var again: DeadForest = DeadForest.new()
	again.trees = 30
	again.stumps = 5
	again.logs = 3
	again.stones = 6
	again.clearing = 8.0
	again.edge = 20.0
	again.position = forest.position
	player.get_parent().add_child(again)
	var twin: StaticBody3D = again.get_child(0, true) as StaticBody3D
	t.check("and is the same every time from its seed", (twin.get_child(17) as Node3D).transform.is_equal_approx((shapes[17] as Node3D).transform), "")
	forest.queue_free()
	again.queue_free()
	await t.step(1)
	var graveyard: Node = (load(GRAVEYARD) as PackedScene).instantiate()
	var dungeon: DungeonLayout = graveyard.get_node("Dungeon") as DungeonLayout
	t.check("the graveyard is a run of clearings in a dead forest the dungeon grows, on ground it sizes", dungeon.ground == graveyard.get_node("Ground")
		and dungeon.forest_margin > 20.0, dungeon.forest_margin)
	graveyard.free()


# --- After the dead forest ---

func _test_boss_after_forest() -> void:
	await _as(&"assassin", 1)
	var group: Node3D = Node3D.new()
	player.get_parent().add_child(group)
	var skeleton: Enemy = SKELETON.instantiate() as Enemy
	skeleton.position = SPOT + Vector3(8.0, 0.05, -6.0)
	group.add_child(skeleton)
	var encounter: BossEncounter = BossEncounter.new()
	encounter.boss_scene = NECROMANCER
	encounter.watched = group
	encounter.position = SPOT + Vector3(0.0, 0.05, -14.0)
	player.get_parent().add_child(encounter)
	await t.step(2)
	encounter._raise()
	var boss: Enemy = encounter.boss
	await t.step_until(func() -> bool: return not boss.is_entering(), 300)
	var before: Vector3 = boss.velocity
	boss.throw(Vector3(10.0, 0.0, 0.0))
	var taken: float = boss.velocity.x - before.x
	before = skeleton.velocity
	skeleton.throw(Vector3(10.0, 0.0, 0.0))
	t.check("a boss takes a third of a push, other enemies all of it", is_equal_approx(taken, 3.5) and is_equal_approx(skeleton.velocity.x - before.x, 10.0), taken)
	t.check("enemies meet the map's invisible walls, as players do", skeleton.collision_mask & HitQuery.BOUNDS_MASK != 0 and boss.collision_mask & HitQuery.BOUNDS_MASK != 0
		and player.collision_mask & HitQuery.BOUNDS_MASK != 0 and Projectile.COLLISION_MASK & HitQuery.BOUNDS_MASK == 0, "")
	Stats.find_in(boss).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	await t.step(2)
	t.check("when the boss falls, the skeletons of its map stay down", not skeleton.respawns, "")
	for node: Node in player.get_parent().get_children():
		if node is LootChest or node == encounter.portal:
			node.queue_free()
	group.queue_free()
	encounter.queue_free()
	await t.step(2)


func _test_drops_after_forest() -> void:
	var oozes: LootTable = load("res://resources/loot/ooze_drops.tres") as LootTable
	var necro: Node = NECROMANCER.instantiate()
	var gear: LootDropper = necro.get_node("LootDropper") as LootDropper
	var rares: LootDropper = necro.get_node("RareDropper") as LootDropper
	t.check("the Novice Necromancer drops 0.2 oozes on average, only of Viscosity", oozes.entries.size() == 1 and oozes.entries[0].item.id == &"ooze_of_viscosity"
		and is_equal_approx(oozes.amount, 0.2) and necro.get_node("OozeDropper") != null, oozes.amount)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 3
	var ranks: Dictionary[int, int] = {}
	for i: int in 400:
		var rank: int = mini(LootTable.roll_quality(random, 0.0, gear.lowest_tier).rank, gear.highest_tier)
		ranks[rank] = ranks.get(rank, 0) + 1
	t.check("its gear is never F: half E, half D", gear.lowest_tier == 1 and not ranks.has(0) and absi(ranks.get(1, 0) - 200) < 40, ranks)
	t.check("and its own items drop one kill in four (halved in round 34)", is_equal_approx(rares.table.amount, 0.25), rares.table.amount)
	necro.free()
	var config: AttributeConfig = load("res://resources/attribute_config.tres") as AttributeConfig
	t.check("levels take six times the experience", config.xp_for_level(1) == 300.0, config.xp_for_level(1))
	var fireball: AttackData = load("res://resources/attacks/fireball_throw.tres") as AttackData
	t.check("the Scroll of Fireball sets what it hits burning", fireball.status == load("res://resources/statuses/burning.tres") and fireball.status_chance == 1.0, "")
	var crusher: Node3D = (load("res://scenes/items/bone_crusher.tscn") as PackedScene).instantiate() as Node3D
	var maul: Node3D = (load("res://scenes/items/maul.tscn") as PackedScene).instantiate() as Node3D
	var head: BoxMesh = (maul.get_node("Head") as MeshInstance3D).mesh as BoxMesh
	var long_axis: Vector3 = (maul.get_node("Head") as Node3D).basis * Vector3.RIGHT
	t.check("greathammers strike with their -Y side, which faces the front when held: the skull looks ahead", (crusher.get_node("EyeLeft") as Node3D).position.y < -0.15
		and (crusher.get_node("Jaw") as Node3D).position.y < 0.0 and head.size.x > head.size.y and absf(long_axis.y) > 0.99, [head.size, long_axis])
	crusher.free()
	maul.free()
	var room: Node3D = (load("res://scenes/maps/graveyard/rooms/ritual.tscn") as PackedScene).instantiate() as Node3D
	var fence: GraveFence = room.get_node("Fence") as GraveFence
	t.check("a graveyard room's fence is an invisible wall far too tall to climb, which shots and the camera pass", fence != null and fence.wall_height >= 30.0, "")
	room.free()


func _skulls(skull: ProjectileData) -> Array[Node]:
	return player.get_parent().get_children().filter(func(node: Node) -> bool: return node is Projectile and (node as Projectile).data == skull)


func _test_bone_crusher_kills() -> void:
	await _as(&"tank", 3)
	player.stats.health_regen = 0.0
	var without: float = player.stats.total_max_health()
	var crusher: ItemInstance = items.wear("bone_crusher")
	await t.step(2)
	var card: ItemCard = ItemCard.of(crusher, player)
	var row: ItemCard.Row = card.row("Health")
	t.check("the Bone Crusher takes some of your health", player.stats.total_max_health() < without - 15.0 and row != null and row.value.begins_with("-")
		and crusher.data.effect is SkullEffect, [without, player.stats.total_max_health(), row.value if row != null else ""])
	var first: Enemy = _add_scene(SKELETON, Vector3(0.0, 0.05, -5.0)) as Enemy
	var second: Enemy = _add_scene(SKELETON, Vector3(4.0, 0.05, -9.0)) as Enemy
	await t.step(2)
	var skull: ProjectileData = load("res://resources/projectiles/flaming_skull.tres") as ProjectileData
	var earlier: Array[Node] = _skulls(skull)
	Stats.find_in(first).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	await t.step(1)
	var sent: Array[Node] = _skulls(skull).filter(func(node: Node) -> bool: return not node in earlier)
	t.check("every kill with it lets loose a flaming skull from the fallen", sent.size() == 1, sent.size())
	var hurt: Stats = Stats.find_in(second)
	await t.step_until(func() -> bool: return hurt.health < hurt.total_max_health() or hurt.is_dead(), 240)
	t.check("which flies at the next enemy", hurt.health < hurt.total_max_health() or hurt.is_dead(), hurt.health)
	items.clear()
	await t.step(2)
	earlier = _skulls(skull)
	var third: Enemy = _add_scene(SKELETON, Vector3(-4.0, 0.05, -9.0)) as Enemy
	await t.step(2)
	hurt.reset()
	hurt.take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	await t.step(1)
	sent = _skulls(skull).filter(func(node: Node) -> bool: return not node in earlier)
	t.check("but not once it is taken off", sent.is_empty(), sent.size())
	third.queue_free()
	first.queue_free()
	second.queue_free()
	await t.step(2)


func _test_world_seed() -> void:
	await _as(&"assassin", 1)
	var seen: Dictionary[String, bool] = {}
	for world: int in 6:
		LootDropper.world_seed = 100 + world
		var bull: Node3D = _add_scene(BULL, Vector3(0.0, 0.05, -6.0))
		await t.step(1)
		Stats.find_in(bull).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, SPOT, player))
		await t.step(1)
		var drops: PackedStringArray = []
		for node: Node in player.get_parent().get_children():
			if node is WorldItem and not node.is_queued_for_deletion():
				drops.append((node as WorldItem).item.title())
				node.queue_free()
		seen[",".join(drops)] = true
		bull.queue_free()
		await t.step(1)
	LootDropper.world_seed = 1
	t.check("what an enemy drops changes with the map's seed, drawn when a map loads", seen.size() >= 3, seen.keys())


func _test_estate_npcs() -> void:
	var estate: Node = (load("res://scenes/maps/estate.tscn") as PackedScene).instantiate()
	var smith: Node3D = estate.get_node_or_null("Castle/Rooms/Forge/Blacksmith") as Node3D
	var hearth: Node3D = estate.get_node_or_null("Castle/Rooms/Forge/Forge") as Node3D
	var body: MeshInstance3D = smith.get_node_or_null("Model/Body") as MeshInstance3D if smith != null else null
	t.check("the Blacksmith, a red torus slime with a big hammer, stands by his forge in the estate's dungeon", body != null and body.mesh is TorusMesh
		and smith.get_node_or_null("Model/Hammer") != null and hearth != null and hearth.get_node("Fire") is SoulFlames and hearth.get_node("Light") is FireLight
		and smith.position.distance_to(hearth.position) < 2.5, "")
	var gobshas: Node = estate.get_node("Harbour/Gobshas")
	t.check("names float on the layer the merchant's portrait leaves out", (gobshas.get_node("Name") as Label3D).layers == VisualLayers.ITEM
		and (smith.get_node("Name") as Label3D).layers == VisualLayers.ITEM, "")
	estate.free()
	t.check("the charge hum is low", (load("res://resources/sounds/charge.tres") as ChipSound).frequency <= 130.0, "")


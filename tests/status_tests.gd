class_name StatusTests
extends RefCounted
## Buffs, debuffs, poison, invisibility, and the plain skeleton (once the strawman).

const SPOT: Vector3 = Vector3(-30.0, 0.05, 34.0)
const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")
const TURRET: PackedScene = preload("res://scenes/maps/practice_turret.tscn")
const SKELETON: PackedScene = preload("res://scenes/enemies/skeleton.tscn")

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


## Loads a status.
static func status(id: String) -> StatusData:
	return load("res://resources/statuses/%s.tres" % id) as StatusData


func run() -> void:
	t.use_config(TestRunner.neutral_config())
	player.queue_class(&"assassin")
	await t.place(SPOT)
	items.clear()
	_test_definitions()
	await _test_running()
	await _test_bonuses()
	await _test_damage()
	await _test_hits()
	await _test_player()
	await _test_effects()
	await _test_invisible()
	await _test_sure_critical()
	await _test_zone()
	await _test_shown()
	await _test_skeleton()
	await _test_repeatable()
	items.clear()
	await t.step(2)


func _test_definitions() -> void:
	var seen: Array[StringName] = []
	for file: String in DirAccess.get_files_at("res://resources/statuses/"):
		var found: StatusData = load("res://resources/statuses/" + file) as StatusData
		if found == null:
			continue
		t.check("%s: a status has an own id, a name and a time" % file, found.id not in seen and String(found.id) == file.get_basename() and not found.display_name.is_empty() and found.duration > 0.0, found.id)
		seen.append(found.id)
	t.check("thirty-eight statuses", seen.size() == 38, seen.size())


func _test_running() -> void:
	var dummy: Node3D = _add(DUMMY)
	# One that can go down, unlike the map's.
	Stats.find_in(dummy).undying = false
	var statuses: Statuses = Statuses.find_in(dummy)
	var events: Array[String] = []
	statuses.started.connect(func(which: StatusData) -> void: events.append("+" + which.id))
	statuses.ended.connect(func(which: StatusData) -> void: events.append("-" + which.id))
	statuses.apply(status("slowed"))
	t.check("a status starts", statuses.has(&"slowed") and statuses.all().size() == 1 and events == ["+slowed"], events)
	await t.step(180)
	t.check("and lasts", statuses.has(&"slowed") and absf(statuses.all()[0].time_left - 1.0) < 0.1, statuses.all()[0].time_left)
	statuses.apply(status("slowed"))
	t.check("again means a fresh time, no second one", statuses.all().size() == 1 and absf(statuses.all()[0].time_left - 4.0) < 0.05 and events.size() == 1, events)
	statuses.apply(status("vulnerable"))
	t.check("different ones run together", statuses.all().size() == 2, statuses.all().size())
	await t.step(250)
	t.check("each ends on its own", not statuses.has(&"slowed") and statuses.has(&"vulnerable") and events == ["+slowed", "+vulnerable", "-slowed"], events)
	statuses.remove(&"vulnerable")
	t.check("or is taken away", statuses.all().is_empty() and events.size() == 4, events)
	statuses.remove(&"vulnerable")
	t.check("once", events.size() == 4, events)
	statuses.apply(status("slowed"))
	Stats.find_in(dummy).take_damage(1000.0)
	t.check("death ends everything", statuses.all().is_empty(), statuses.all().size())
	statuses.apply(status("slowed"))
	t.check("the dead get nothing", statuses.all().is_empty(), "")
	dummy.queue_free()
	await t.step(1)


func _test_bonuses() -> void:
	var dummy: Node3D = _add(DUMMY)
	var stats: Stats = Stats.find_in(dummy)
	var statuses: Statuses = Statuses.find_in(dummy)
	statuses.apply(status("vulnerable"))
	stats.take_damage(20.0)
	t.check("vulnerable ones take a quarter more", is_equal_approx(stats.health, 75.0), stats.health)
	statuses.apply(status("sealed"))
	t.check("sealed ones deal a quarter less", is_equal_approx(Hit.make(20.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, dummy).amount, 15.0), "")
	statuses.clear()
	stats.take_damage(20.0)
	t.check("afterwards nothing is left", is_equal_approx(stats.health, 55.0) and is_equal_approx(Hit.make(20.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, dummy).amount, 20.0), stats.health)
	dummy.queue_free()
	await t.step(1)


func _test_damage() -> void:
	var dummy: Node3D = _add(DUMMY)
	var stats: Stats = Stats.find_in(dummy)
	stats.undying = false
	var taken: Array[float] = []
	stats.damaged.connect(func(amount: float, type: DamageType.Kind, _critical: bool) -> void:
		if type == DamageType.Kind.POISON:
			taken.append(amount))
	stats.dodge_half = 0.0
	var slippery: StatBonuses = StatBonuses.new()
	slippery.dodge_chance = 1.0
	slippery.flat_reduction = 50.0
	stats.set_bonuses(slippery)
	var poison: StatusData = status("poisoned").duplicate() as StatusData
	poison.bonuses = slippery
	Statuses.find_in(dummy).apply(poison, player, 2.0)
	await t.step(200)
	t.check("poison hurts twice a second, whatever is dodged", taken.size() == 6 and is_equal_approx(taken[0], 5.0), taken)
	t.check("in all its strength times its time", is_equal_approx(stats.health, 70.0), stats.health)
	t.check("whoever caused it is the attacker", stats.get_last_attacker() == player, stats.get_last_attacker())
	t.check("poison is no magic", not DamageType.is_magic(DamageType.Kind.POISON) and not DamageType.is_hit(DamageType.Kind.POISON) and DamageType.is_magic(DamageType.Kind.ARCANE) and DamageType.is_magic(DamageType.Kind.FROST), "")
	var xp: float = player.progression.xp
	stats.health = 4.0
	Statuses.find_in(dummy).apply(status("poisoned"), player, 2.0)
	await t.step(40)
	t.check("a kill by poison counts", stats.is_dead() and player.progression.xp > xp, [stats.health, player.progression.xp])
	t.check("and ends the poison", Statuses.find_in(dummy).all().is_empty(), "")
	player.progression.reset()
	dummy.queue_free()
	var other: Node3D = _add(DUMMY)
	var gone: Node3D = Node3D.new()
	Statuses.find_in(other).apply(status("poisoned"), gone)
	gone.free()
	await t.step(40)
	t.check("an attacker may be gone", Stats.find_in(other).health < 100.0, Stats.find_in(other).health)
	other.queue_free()
	await t.step(1)


func _test_hits() -> void:
	var dummy: Node3D = _add(DUMMY)
	var stats: Stats = Stats.find_in(dummy)
	var statuses: Statuses = Statuses.find_in(dummy)
	var hit: Hit = Hit.make(5.0, DamageType.Kind.PHYSICAL, SPOT, player)
	hit.status = status("slowed")
	stats.take_hit(hit.with(3.0, SPOT))
	t.check("a hit can carry one, copies too", statuses.has(&"slowed"), "")
	statuses.clear()
	stats.team = &"players"
	stats.take_hit(hit)
	t.check("not to allies", statuses.all().is_empty(), "")
	stats.team = &"enemies"
	stats.dodge_half = 0.0
	var slippery: StatBonuses = StatBonuses.new()
	slippery.dodge_chance = 1.0
	stats.set_bonuses(slippery)
	stats.take_hit(hit)
	t.check("nor to those who dodge", statuses.all().is_empty(), "")
	stats.set_bonuses(StatBonuses.new())
	var shot: AttackData = load("res://resources/attacks/frost_throw.tres") as AttackData
	dummy.global_position = SPOT + Vector3(0.0, 0.0, -4.0)
	dummy.reset_physics_interpolation()
	await t.place(SPOT)
	player.combat.prime(shot, ItemInstance.create(ItemTests.load_item("scroll_of_frost"), ItemQuality.all()[3]))
	t.input.look = Vector3(0.0, 0.0, -1.0)
	await _attack()
	await t.step(30)
	t.check("frost slows what it hits", statuses.has(&"slowed") and stats.health < 80.0, stats.health)
	dummy.queue_free()
	await t.step(1)


func _test_player() -> void:
	await t.place(SPOT)
	player.statuses.apply(status("fizzy"))
	t.check("a buff works on players", is_equal_approx(player.stats.total_move_speed(), 1.2) and is_equal_approx(player.movement.motor.speed_multiplier, 1.2), player.stats.total_move_speed())
	var shawl: ItemInstance = items.wear("moss_shawl")
	t.check("beside gear", is_equal_approx(player.stats.total_move_speed(), 1.26), player.stats.total_move_speed())
	player.inventory.apply(InventoryCommand.to_bag(shawl))
	player.statuses.remove(&"fizzy")
	t.check("and ends", is_equal_approx(player.stats.total_move_speed(), 1.0), player.stats.total_move_speed())
	player.statuses.apply(status("giant"))
	t.check("attributes too", player.attributes.total.might >= 20.0, player.attributes.total.might)
	player.queue_respawn()
	await t.step(2)
	t.check("a respawn ends everything", player.statuses.all().is_empty() and player.attributes.gear.might == 0.0, player.attributes.gear.might)
	player.statuses.apply(status("fizzy"))
	player.queue_class(&"assassin")
	await t.step(2)
	t.check("so does another class", player.statuses.all().is_empty() and is_equal_approx(player.movement.motor.speed_multiplier, 1.0), "")
	items.clear()


func _test_effects() -> void:
	# No status of the game runs an effect like a pet's now.
	var called: StatusData = StatusData.new()
	called.id = &"called_pill_bug"
	called.duration = 20.0
	called.is_good = true
	called.effect = ItemTests.load_item("pill_bug").effect
	player.statuses.apply(called, player, 1.0, ItemQuality.all()[6])
	var running: Array[ItemEffect] = player.effects.all()
	t.check("a status can run an effect", running.size() == 1 and running[0] is MinionEffect and running[0].quality.rank == 6, running.size())
	t.check("which is no set buff", player.effects.buffs().is_empty(), "")
	items.wear("fizzy_cork")
	t.check("beside those of items", player.effects.all().size() == 2 and player.effects.all().has(running[0]), player.effects.all().size())
	player.statuses.remove(&"called_pill_bug")
	t.check("until it ends", player.effects.all().size() == 1 and not player.effects.all()[0] is MinionEffect, player.effects.all().size())
	items.clear()
	await t.step(1)


func _test_invisible() -> void:
	await t.place(SPOT)
	var turret: PracticeTurret = _add(TURRET, Vector3(0.0, 0.0, -6.0)) as PracticeTurret
	await t.step(5)
	t.check("a turret sees players", turret._find_target() == player, turret._find_target())
	player.statuses.apply(status("cloaked"))
	t.check("not invisible ones", player.statuses.is_invisible() and turret._find_target() == null, turret._find_target())
	var visual: BlobVisual = player.get_node("BlobVisual") as BlobVisual
	items.wear("mushroom_cap")
	var worn: EquipmentVisual = player.get_node("EquipmentVisual") as EquipmentVisual
	await t.step(40)
	t.check("the body fades, and what it wears hides", visual.current_fade() > 0.9 and not worn._worn[Equipment.Slot.HAT].visible, visual.current_fade())
	player.stats.take_damage(5.0)
	t.check("being hit does not end it", player.statuses.is_invisible(), "")
	await _attack()
	t.check("an attack does", not player.statuses.is_invisible() and turret._find_target() == player, "")
	await t.step(40)
	t.check("then everything is seen again", visual.current_fade() < 0.1 and worn._worn[Equipment.Slot.HAT].visible, visual.current_fade())
	player.statuses.apply(status("cloaked"))
	await t.step(250)
	t.check("or time does", not player.statuses.is_invisible(), "")
	var other: Player = t.map.get_node("TestPlayer") as Player
	other.statuses.apply(status("cloaked"))
	await t.step(3)
	var prompts: WorldPrompts = player.get_parent().get_node("WorldPrompts") as WorldPrompts
	t.check("others lose their nameplate", not prompts.nameplate_of(other).active, "")
	other.statuses.clear()
	turret.queue_free()
	items.clear()
	player.stats.reset()
	await t.step(2)


func _test_sure_critical() -> void:
	await t.place(SPOT)
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -1.2))
	var hits: Array[bool] = []
	Stats.find_in(dummy).damaged.connect(func(_amount: float, _type: DamageType.Kind, critical: bool) -> void: hits.append(critical))
	player.stats.critical_chance = -1.0
	items.wear("dagger")
	player.statuses.apply(status("cloaked"))
	await _attack()
	await t.step(30)
	await _attack()
	await t.step(30)
	t.check("the next attack is a critical hit, the one after it is not", hits == [true, false], hits)
	player.statuses.apply(status("cloaked"))
	await _attack()
	await t.step(30)
	t.check("between attacks nothing is for sure", player.combat.roll_critical() == 1.0, "")
	player.stats.critical_chance = 0.0
	player.refresh_stats()
	dummy.queue_free()
	items.clear()
	player.statuses.clear()
	await t.step(2)


func _test_zone() -> void:
	await t.place(SPOT)
	var near: Node3D = _add(DUMMY, Vector3(6.0, 0.0, 0.0))
	var far: Node3D = _add(DUMMY, Vector3(11.0, 0.0, 0.0))
	var ally: Node3D = _add(DUMMY, Vector3(6.0, 0.0, 1.5))
	Stats.find_in(ally).team = &"players"
	var cause: Hit = Hit.make(0.0, DamageType.Kind.POISON, SPOT, player)
	cause.status_power = 2.0
	var zone: GroundZone = GroundZone.spawn(player.get_parent() as Node3D, load("res://resources/statuses/poison_puddle.tres") as ZoneData, SPOT + Vector3(6.5, 2.0, 0.0), cause)
	t.check("a zone lies on the ground", absf(zone.global_position.y) < 0.05, zone.global_position)
	await t.step(60)
	t.check("enemies in it are poisoned", Statuses.find_in(near).has(&"poisoned") and Stats.find_in(near).health < 96.0, Stats.find_in(near).health)
	t.check("not others, nor allies", Statuses.find_in(far).all().is_empty() and Statuses.find_in(ally).all().is_empty() and player.statuses.all().is_empty(), "")
	await t.step(250)
	t.check("it dries up", not is_instance_valid(zone), "")
	await t.step(60)
	t.check("the poison goes on for a while", Statuses.find_in(near).has(&"poisoned"), "")
	await t.step(140)
	t.check("then it is over", not Statuses.find_in(near).has(&"poisoned") and Stats.find_in(near).get_last_attacker() == player, "")
	for dummy: Node3D in [near, far, ally]:
		dummy.queue_free()
	await t.step(1)


func _test_shown() -> void:
	var list: BuffList = player.get_parent().get_node("Hud/Buffs") as BuffList
	player.statuses.apply(status("fizzy"))
	player.statuses.apply(status("vulnerable"))
	t.check("the HUD names them", list.names() == PackedStringArray(["Fizzy", "Vulnerable"]), list.names())
	player.statuses.clear()
	t.check("as long as they last", list.names().is_empty(), list.names())
	var dummy: Node3D = _add(DUMMY)
	Statuses.find_in(dummy).apply(status("slowed"))
	var words: Array[String] = []
	for node: Node in dummy.get_parent().get_children():
		if node is DamageNumber:
			words.append((node as DamageNumber).text)
	t.check("a word over the enemy says so", "Slowed" in words, words)
	dummy.queue_free()
	await t.step(1)


func _test_skeleton() -> void:
	await t.place(SPOT)
	var straw: Enemy = _add(SKELETON, Vector3(0.0, 0.1, -8.0)) as Enemy
	var stats: Stats = Stats.find_in(straw)
	await t.step(60)
	var walked: float = straw.global_position.z - (SPOT.z - 8.0)
	t.check("it walks to players it sees", walked > 2.0, walked)
	var before: float = player.stats.health
	await t.step(150)
	t.check("and hits them", player.stats.health < before and straw.global_position.distance_to(player.global_position) < 1.8, [player.stats.health, straw.global_position])
	player.stats.reset()
	player.statuses.apply(status("cloaked"))
	await t.step(60)
	var lost: float = straw.global_position.distance_to(player.global_position)
	t.check("invisible players are lost, so it goes back", lost > 2.2 and player.stats.health == player.stats.total_max_health(), lost)
	player.statuses.clear()
	await t.place(SPOT + Vector3(30.0, 0.0, 0.0))
	await t.step(240)
	t.check("to its place", Vector2(straw.global_position.x - SPOT.x, straw.global_position.z - SPOT.z + 8.0).length() < 0.8, straw.global_position)
	Knockback.explode(straw.get_world_3d(), straw.global_position + Vector3(1.0, 0.0, 0.0), 3.0, 12.0)
	await t.step(6)
	t.check("it can be thrown", straw.velocity.length() > 5.0 and not straw.is_on_floor(), straw.velocity)
	await t.step(200)
	var speeds: Array[float] = []
	for is_slow: bool in [false, true]:
		straw.global_position = SPOT + Vector3(0.0, 0.1, -10.0)
		straw.velocity = Vector3.ZERO
		await t.place(SPOT)
		if is_slow:
			Statuses.find_in(straw).apply(status("slowed"))
		await t.step(40)
		speeds.append(Vector2(straw.velocity.x, straw.velocity.z).length())
	t.check("slowed it walks a quarter slower", absf(speeds[1] / speeds[0] - 0.75) < 0.02, speeds)
	# Its own time to come back is long; 6 s here.
	straw.recover_time = 6.0
	stats.take_damage(1000.0)
	await t.step(60)
	var lying: Vector3 = straw.global_position
	await t.step(60)
	t.check("knocked out it stays", straw.global_position.distance_to(lying) < 0.05 and stats.is_dead(), "")
	await t.step(300)
	t.check("and comes back", not stats.is_dead() and stats.health == 80.0, stats.health)
	var table: LootTable = (straw.get_node("LootDropper") as LootDropper).table
	t.check("it drops the common table, jellies too, and no trophy any more", table.resource_path.ends_with("dummy_loot.tres") and _drops(table, &"red_jelly") and not _drops(load("res://resources/loot/turret_loot.tres") as LootTable, &"turret_trophy"), "")
	straw.queue_free()
	player.stats.reset()
	await t.step(2)


func _test_repeatable() -> void:
	var tracks: Array[PackedVector3Array] = []
	for run_index: int in 2:
		player.queue_respawn()
		await t.place(SPOT)
		var straw: Node3D = _add(SKELETON, Vector3(0.0, 0.1, -6.0))
		var cause: Hit = Hit.make(0.0, DamageType.Kind.POISON, SPOT, player)
		var zone: GroundZone = GroundZone.spawn(player.get_parent() as Node3D, load("res://resources/statuses/poison_puddle.tres") as ZoneData, SPOT + Vector3(0.0, 1.0, -4.0), cause)
		var track: PackedVector3Array = []
		for i: int in 150:
			await t.step(1)
			track.append(Vector3(straw.global_position.x, straw.global_position.z, Stats.find_in(straw).health))
		tracks.append(track)
		straw.queue_free()
		zone.queue_free()
		await t.step(2)
	t.check("the same happens again: walking, poison and all", tracks[0] == tracks[1] and tracks[0][149].z < 80.0, tracks[0][149])


# --- Helpers ---

func _drops(table: LootTable, id: StringName) -> bool:
	return table.entries.any(func(entry: LootEntry) -> bool: return entry.item.id == id)


func _add(scene: PackedScene, offset: Vector3 = Vector3(4.0, 0.0, 0.0)) -> Node3D:
	var made: Node3D = scene.instantiate() as Node3D
	made.position = SPOT + offset
	player.get_parent().add_child(made)
	made.reset_physics_interpolation()
	return made


func _attack() -> void:
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(2)

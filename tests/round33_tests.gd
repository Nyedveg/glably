class_name Round33Tests
extends RefCounted
## Round 33: flame walls that hold at every side of a room, relics and legendary items in the gear score, the
## Necromancer's entrance, three familiars at once, the list of allies, and the body armors: an effect each, the
## new ones, status resistance, flat reduction, Baggy Skin as an accessory.

const ROOMS: String = "res://scenes/maps/graveyard/rooms/%s.tscn"
const LONE: Vector3 = Vector3(-400.0, 0.0, -700.0)
const FIELD: Vector3 = Vector3(-900.0, 0.0, 700.0)
const SPOT: Vector3 = Vector3(-30.0, 0.05, 40.0)
const ARMORS: Array[String] = ["bark_vest", "tin_barrel", "moss_shawl", "chain_shirt", "quilted_robe", "greased_coat", "plate_armor", "stuffed_coat", "travellers_coat", "herbalists_apron"]

var t: TestRunner
var items: ItemTests
var player: Player
var stats: Stats
var tiers: Array[ItemQuality]
var other: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	stats = player.stats
	tiers = ItemQuality.all()


func run() -> void:
	other = t.map.get_node("TestPlayer") as Player
	items.clear()
	await _test_flames_hold("graveyard")
	await _test_flames_hold("graveyard_xl")
	_test_scores()
	await _test_entrance()
	await _test_three_familiars()
	await _test_allies()
	_test_armor_data()
	t.use_config(TestRunner.neutral_config())
	await _test_aura()
	await _test_conditions()
	await _test_ward()
	await _test_cap()
	await _test_first_hit()
	await _test_slippery()
	await _test_regrowth()
	await _test_status_resistance()
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	items.clear()
	player.queue_class(&"assassin")
	await t.place(TestRunner.OPEN_GROUND)


# --- Helpers ---

func _ground(at: Vector3) -> BlockoutBox:
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(110.0, 2.0, 110.0)
	ground.position = at + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(ground)
	return ground


## Wears one armor and nothing else, full and out of combat.
func _in(id: String, rank: int = 0) -> void:
	items.clear()
	player.statuses.clear()
	items.wear(id, InventoryCommand.ANY_SLOT, rank)
	await t.step(2)
	stats.reset()
	await t.step(1)


## What a hit takes from armor and health together.
func _taken(amount: float, type: DamageType.Kind = DamageType.Kind.PHYSICAL) -> float:
	var before: float = stats.health + stats.armor * stats.total_armor_strength()
	stats.take_hit(Hit.make(amount, type, player.global_position + Vector3.FORWARD, null))
	return before - stats.health - stats.armor * stats.total_armor_strength()


func _running(of: Player, id: StringName) -> Statuses.Running:
	for entry: Statuses.Running in of.statuses.all():
		if entry.status.id == id:
			return entry
	return null


# --- Flame walls ---

func _test_flames_hold(file: String) -> void:
	var room: DungeonRoom = (load(ROOMS % file) as PackedScene).instantiate() as DungeonRoom
	# Only its fence, so nothing stands in the way.
	for child: Node in room.get_children():
		if not child is GraveFence:
			room.remove_child(child)
			child.free()
	room.open(room.doors(), room.doors())
	var guard: Enemy = (load("res://scenes/enemies/skeleton.tscn") as PackedScene).instantiate() as Enemy
	guard.dormant = true
	guard.respawns = false
	guard.position = Vector3(-6.0, 0.05, -6.0)
	room.add_child(guard)
	var ground: BlockoutBox = _ground(LONE)
	room.position = LONE
	player.get_parent().add_child(room)
	await t.place(LONE + Vector3(-9.0, 0.05, 3.0))
	room.wake()
	await t.step(3)
	stats.undying = true
	var leaks: Array[String] = []
	var shut_out: Array[String] = []
	for door: DungeonRoom.Door in room.doors():
		var at: Vector3 = room.to_global(Vector3(door.point.x, 0.05, door.point.y))
		var out: Vector3 = Vector3(door.out.x, 0.0, door.out.y)
		var along: Vector3 = Vector3(door.out.y, 0.0, door.out.x)
		for offset: float in [-1.6, 0.0, 1.6]:
			await t.place(at - out * 2.2 + along * offset)
			t.input.move = door.out
			await t.step(45)
			if not room.is_inside(player.global_position):
				leaks.append("%s at %.1f" % [door.point, offset])
		await t.place(at + out * 2.5 + along * 0.8)
		t.input.move = -door.out
		if not await t.step_until(func() -> bool: return room.is_inside(player.global_position - out), 90):
			shut_out.append(str(door.point))
		await t.step(30)
	t.input.release_all()
	t.check("%s: at all %d doors, over the whole width, nobody gets out through the flames" % [file, room.doors().size()], room.is_awake and leaks.is_empty(), leaks)
	t.check("%s: and whoever is outside walks in" % file, shut_out.is_empty(), shut_out)
	stats.undying = false
	room.queue_free()
	ground.queue_free()
	await t.place(SPOT)


# --- Scores ---

func _test_scores() -> void:
	var off: Array[String] = []
	for id: String in ["bone_crusher", "budget_phylactery", "kicking_crossbow", "baggy_skin"]:
		var relic: ItemData = ItemTests.load_item(id)
		var plain: ItemData = relic.duplicate() as ItemData
		plain.category = ItemData.Category.REGULAR
		var legend: ItemData = relic.duplicate() as ItemData
		legend.category = ItemData.Category.LEGENDARY
		var scores: Array[float] = []
		for data: ItemData in [plain, relic, legend]:
			scores.append(float(GearScore.of_item(ItemInstance.create(data, tiers[3]))))
		if absf(scores[1] / scores[0] - 1.25) > 0.01 or absf(scores[2] / scores[0] - 1.5) > 0.01:
			off.append("%s %s" % [id, scores])
	t.check("a relic scores 1.25 times a regular item of its tier, a legendary one 1.5 times", off.is_empty(), off)


# --- The entrance ---

func _test_entrance() -> void:
	player.queue_class(&"tank")
	var room: DungeonRoom = (load(ROOMS % "ritual") as PackedScene).instantiate() as DungeonRoom
	var south: Array[DungeonRoom.Door] = []
	south.assign(room.doors().filter(func(door: DungeonRoom.Door) -> bool: return door.side() == DungeonRoom.Side.SOUTH))
	room.open(south, south)
	room.position = LONE
	var ground: BlockoutBox = _ground(LONE)
	player.get_parent().add_child(room)
	var encounter: BossEncounter = room.get_node("BossEncounter") as BossEncounter
	await t.place(LONE + Vector3(0.0, 0.05, 40.0))
	# The layout would roll its casters.
	for i: int in encounter.kills_needed:
		var caster: Enemy = (load("res://scenes/enemies/skeleton_caster.tscn") as PackedScene).instantiate() as Enemy
		caster.respawns = false
		caster.position = Vector3(i - 2.0, 1.0, -4.0)
		encounter.watched.add_child(caster)
		await t.step(1)
		Stats.find_in(caster).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, player.global_position, player))
	await t.step_until(func() -> bool: return encounter.kills >= encounter.kills_needed, 900)
	await t.step(10)
	var slept: bool = encounter.kills == encounter.kills_needed and not encounter.is_presenting() and not room.is_awake
	stats.undying = true
	var intro: BossIntro = player.get_parent().get_node("BossIntro") as BossIntro
	var hud: CanvasLayer = player.get_parent().get_node("Hud") as CanvasLayer
	var hit: Array[float] = []
	var count_hit: Callable = func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: hit.append(amount)
	var doors_at: Vector3 = encounter.global_position
	await t.place(doors_at + Vector3(1.0, 0.1, 9.0))
	await t.step(2)
	t.check("the doors wait for a player in the room, whose flames then burn although its casters fell before", slept and encounter.is_presenting() and encounter.boss == null
		and room.is_awake and room.walls[0].is_lit, [slept, encounter.is_presenting(), room.is_awake])
	await t.step(5)
	t.check("a camera of its own films it, without the HUD", intro.visible and intro.encounter == encounter and not hud.visible, [intro.visible, hud.visible])
	stats.damaged.connect(count_hit)
	var burst: bool = await t.step_until(func() -> bool: return encounter.boss != null, 120)
	await t.step(1)
	var push: Vector3 = player.velocity
	t.check("the doors burst open in a wave that throws players away from them, from 9 m too, without hurting them", burst and push.z > 5.0 and hit.is_empty(), [push, hit])
	var boss: Enemy = encounter.boss
	boss.throw(Vector3(0.0, 0.0, -30.0))
	await t.place(doors_at + Vector3(0.0, 0.1, 3.0))
	await t.step(20)
	t.check("nothing reaches or stops the boss while it walks out", boss.collision_layer == 0 and boss.is_rising() and boss.global_position.z > doors_at.z + 0.2, boss.global_position - doors_at)
	await t.place(doors_at + Vector3(1.0, 0.1, 12.0))
	await t.step_until(func() -> bool: return not encounter.is_presenting(), 300)
	var way: Vector3 = boss.global_position - doors_at
	t.check("until it stands 5 m in front of them", absf(way.z - encounter.walk_distance) < 0.5 and absf(way.x) < 0.5 and boss.collision_layer != 0, way)
	await t.step(5)
	t.check("then the HUD and the own camera are back", not intro.visible and hud.visible and player.get_viewport().get_camera_3d() != intro._eye, "")
	var ahead: float = 1.0
	while intro.camera.is_gliding():
		await t.step(1)
		ahead = minf(ahead, -intro.camera.global_basis.z.dot(intro.camera.global_position.direction_to(boss.global_position + Vector3.UP)))
	t.check("and the boss stays in the picture on the way back", ahead > 0.6, ahead)
	t.check("the player was free to be hurt by nobody meanwhile", hit.is_empty(), hit)
	stats.damaged.disconnect(count_hit)
	Stats.find_in(boss).take_hit(Hit.make(1000000.0, DamageType.Kind.PHYSICAL, player.global_position, player))
	await t.step(5)
	t.check("the entrance comes once", encounter.is_done and not encounter.is_presenting(), "")
	stats.undying = false
	for node: Node in player.get_parent().get_children():
		if node is LootChest or node is TeleportDoor:
			node.queue_free()
	room.queue_free()
	ground.queue_free()
	await t.place(SPOT)
	items.clear()


# --- Familiars and allies ---

func _test_three_familiars() -> void:
	player.queue_class(&"caster")
	var ground: BlockoutBox = _ground(FIELD)
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	items.clear()
	var brush: ItemInstance = items.wear("paintbrush")
	await t.step(2)
	var paint: PaintSpell = load("res://resources/spells/paint.tres") as PaintSpell
	var made: Array[Familiar] = []
	for i: int in 3:
		paint.cast(player, brush)
		await t.step(3)
		made.append(Familiar.all_of(player).back())
	t.check("three painted creatures stand at once", Familiar.all_of(player) == made, Familiar.all_of(player).size())
	await t.step(120)
	var nearest: float = INF
	for i: int in 3:
		nearest = minf(nearest, made[i].global_position.distance_to(made[(i + 1) % 3].global_position))
	t.check("a little apart from each other", nearest > 0.7, nearest)
	paint.cast(player, brush)
	await t.step(3)
	var now: Array[Familiar] = Familiar.all_of(player)
	t.check("a fourth takes the place of the oldest", now.size() == 3 and not is_instance_valid(made[0]) and now[0] == made[1], now.size())
	var list: AllyList = player.get_parent().get_node("Hud/Allies") as AllyList
	await t.step(3)
	var painted: Array[Ally] = list.shown().filter(func(ally: Ally) -> bool: return ally.keeper == player)
	t.check("the ally list shows them with the tier of the brush and without gloop", painted.size() == 3 and painted[0].quality == brush.quality
		and painted[0].title() == "Spider" and not AllyList.has_gloop(painted[0]), list.shown().size())
	stats.die()
	await t.step(60)
	t.check("they stay while their painter is down", player.is_downed() and Familiar.all_of(player).size() == 3, Familiar.all_of(player).size())
	var left: Array[String] = []
	var note: Callable = func(text: String) -> void: left.append(text)
	player.inventory.message.connect(note)
	await t.place(FIELD + Vector3(0.0, 0.05, 45.0))
	await t.step(3)
	player.inventory.message.disconnect(note)
	t.check("further than 35 m away they are gone, and the painter is told", Familiar.all_of(player).is_empty() and left.any(func(text: String) -> bool: return text.contains("left behind")), left)
	items.clear()
	ground.queue_free()
	await t.place(SPOT)


func _test_allies() -> void:
	var list: AllyList = player.get_parent().get_node("Hud/Allies") as AllyList
	var buffs: Control = player.get_parent().get_node("Hud/Buffs") as Control
	await t.step(3)
	var shown: Array[Ally] = list.shown()
	t.check("Pudding is the only ally, with name, level and gloop; the own character and enemies are none", shown.size() == 1 and shown[0].get_parent() == other
		and shown[0].title() == "Pudding" and shown[0].level() == other.progression.level and AllyList.has_gloop(shown[0]) and shown[0].stats() == other.stats, shown.size())
	t.check("the buffs stand below the list", is_equal_approx(buffs.position.y, list._below_top + list.height()) and list.height() > 10.0, [buffs.position.y, list.height()])
	t.check("every enemy is nobody's ally", t.get_tree().get_nodes_in_group(Ally.GROUP).all(func(node: Node) -> bool: return not node.get_parent() is Enemy or node.get_parent() is Familiar), "")
	other.stats.die()
	await t.step(3)
	t.check("an ally who is down shows how long they have", list.shown().size() == 1 and shown[0].down_left() > 25.0, shown[0].down_left())
	other.queue_respawn()
	await t.step(3)
	t.check("and stands again", shown[0].down_left() == 0.0, "")
	var team: StringName = other.stats.team
	other.stats.team = &"others"
	await t.step(3)
	t.check("a player of another team is no ally", list.shown().is_empty(), list.shown().size())
	other.stats.team = team


# --- Body armors ---

func _test_armor_data() -> void:
	var texts: Array[String] = []
	var wrong: Array[String] = []
	var loot: LootTable = load("res://resources/loot/dummy_loot.tres") as LootTable
	var armors: Array[StringName] = []
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData if file.ends_with(".tres") else null
		if data == null or data.kind != ItemData.Kind.ARMOR:
			continue
		armors.append(data.id)
		var text: String = "" if data.effect == null else data.effect.describe(tiers[0], null)[0]
		if text.is_empty() or text in texts or not loot.entries.any(func(entry: LootEntry) -> bool: return entry.item == data):
			wrong.append(String(data.id))
		texts.append(text)
	t.check("ten body armors, each with a protective effect of its own, all in the common loot", armors.size() == ARMORS.size() and wrong.is_empty(), [armors, wrong])
	for id: String in ARMORS:
		t.check("%s is one of them" % id, StringName(id) in armors, "")
	var card: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("chain_shirt"), tiers[6]), player)
	t.check("the card says it with the tier's numbers", "You and allies within 6 m: +11% physical resistance." in card.effect_lines, card.effect_lines)
	t.check("the Plate Armor exists from A", not ItemTests.load_item("plate_armor").exists_at(tiers[4]) and ItemTests.load_item("plate_armor").exists_at(tiers[5]), "")
	var skin: ItemData = ItemTests.load_item("baggy_skin")
	t.check("Baggy Skin is an accessory now, a relic with its patterns and its effect", skin.kind == ItemData.Kind.ACCESSORY and skin.grid_size == Vector2i.ONE
		and skin.category == ItemData.Category.RELIC and skin.skin != null and skin.effect is LooseEffect, skin.kind)
	t.check("status resistance has a value, a name and a picture", ItemValues.get_values().points.has(&"status_resistance") and StatBonuses.NAMES.has(&"status_resistance")
		and StatIcon.SHAPES.has(&"status_resistance"), "")


func _test_aura() -> void:
	player.queue_class(&"assassin")
	other.statuses.clear()
	var home: Transform3D = other.global_transform
	await t.place(other.global_position + Vector3(3.0, 0.05, 0.0))
	items.clear()
	await t.step(80)
	var own_before: float = other.stats.bonus(&"physical_resistance")
	var flat_before: float = other.stats.total_flat_reduction()
	await _in("chain_shirt")
	await t.step(35)
	var aura: AuraEffect = player.effects.all().filter(func(effect: ItemEffect) -> bool: return effect is AuraEffect)[0]
	t.check("the Chain Shirt's aura gives its wearer and allies near physical resistance", player.statuses.has(&"linked") and other.statuses.has(&"linked")
		and other.stats.bonus(&"physical_resistance") > own_before + 0.07 and aura.has_company, other.stats.bonus(&"physical_resistance"))
	var ring: AuraVisual = player.find_children("*", "AuraVisual", true, false)[0] as AuraVisual
	await t.step(2)
	t.check("a faint ring shows its reach meanwhile", ring.visible and is_equal_approx(ring.ring.scale.x, 6.0), ring.ring.scale)
	await t.place(home.origin + Vector3(14.0, 0.05, 0.0))
	await t.step(100)
	t.check("out of reach it ends", not other.statuses.has(&"linked") and not aura.has_company and not ring.visible, "")
	# A better one of the same kind is not replaced.
	await t.place(other.global_position + Vector3(3.0, 0.05, 0.0))
	await t.step(5)
	other.statuses.clear()
	var linked: StatusData = load("res://resources/statuses/linked.tres") as StatusData
	other.statuses.apply(linked.at_tier(tiers[6]), null, 1.0, tiers[6])
	await t.step(40)
	var kept: Statuses.Running = _running(other, &"linked")
	var strong: float = other.stats.bonus(&"physical_resistance") - own_before
	t.check("auras of a kind do not add up, the best counts", kept != null and kept.quality == tiers[6] and absf(strong - 0.08 * tiers[6].share_multiplier) < 0.001, strong)
	await _in("plate_armor", 5)
	other.statuses.clear()
	await t.step(35)
	var own: float = stats.total_flat_reduction()
	t.check("the Plate Armor gives allies about half of its flat reduction, not its wearer more", not player.statuses.has(&"covered") and absf(own - 2.72) < 0.05
		and absf((other.stats.total_flat_reduction() - flat_before) / own - 0.5) < 0.03, [own, other.stats.total_flat_reduction() - flat_before])
	stats.take_damage(10.0)
	await _in("herbalists_apron")
	await t.step(35)
	t.check("the Herbalist's Apron gives allies status resistance", is_equal_approx(other.stats.bonus(&"status_resistance"), 0.25) and not player.statuses.has(&"herbs"), other.stats.bonus(&"status_resistance"))
	items.clear()
	other.statuses.clear()
	other.global_transform = home
	await t.place(SPOT)


func _test_conditions() -> void:
	await t.place(TestRunner.OPEN_GROUND)
	await _in("tin_barrel")
	var standing: float = _taken(10.0)
	t.input.crouch = true
	await t.step(20)
	var crouched: float = _taken(10.0)
	t.input.crouch = false
	await t.step(40)
	t.check("the Tin Barrel takes a fifth off while its wearer crouches, and only then", is_equal_approx(standing, 10.0) and is_equal_approx(crouched, 8.0)
		and not player.statuses.has(&"hunkered"), [standing, crouched])
	await _in("moss_shawl")
	var before: float = stats.bonus(&"dodge_chance")
	t.input.move = TestRunner.NORTH
	await t.step(30)
	var walking: bool = player.statuses.has(&"windborne")
	t.input.release_all()
	player.velocity = Vector3(16.0, 5.0, 0.0)
	await t.step(6)
	var fast: float = stats.bonus(&"dodge_chance") - before
	await t.place(TestRunner.OPEN_GROUND)
	await t.step(50)
	t.check("the Moss Shawl gives dodge while its wearer is faster than walking, not while walking", not walking and is_equal_approx(fast, 0.15) and not player.statuses.has(&"windborne"), [walking, fast])


func _test_ward() -> void:
	await t.place(SPOT)
	await _in("quilted_robe")
	var swallowed: Array[int] = [0]
	var count: Callable = func() -> void: swallowed[0] += 1
	stats.swallowed.connect(count)
	var physical: float = _taken(10.0)
	var burn: Hit = Hit.make(5.0, DamageType.Kind.FIRE, Stats.NO_SOURCE, null)
	burn.over_time = true
	stats.take_hit(burn)
	var not_yet: bool = not player.statuses.has(&"ward_spent")
	var first: float = _taken(10.0, DamageType.Kind.FIRE)
	var second: float = _taken(10.0, DamageType.Kind.FROST)
	t.check("the Quilted Robe swallows one magic hit whole, no physical one and no burning", physical > 9.0 and not_yet and first == 0.0 and second > 8.0 and swallowed[0] == 1, [physical, first, second])
	items.clear()
	items.wear("quilted_robe")
	await t.step(2)
	t.check("taking it off and on again does not make it ready", _taken(10.0, DamageType.Kind.FIRE) > 8.0, "")
	stats.undying = true
	await t.step(12 * 60)
	t.check("after 12 s it is", _taken(10.0, DamageType.Kind.FIRE) == 0.0, "")
	stats.undying = false
	stats.swallowed.disconnect(count)


func _test_cap() -> void:
	await _in("stuffed_coat")
	var most: float = stats.total_max_health()
	_taken(100000.0)
	t.check("in the Stuffed Coat no hit takes more than 40% of the health", is_equal_approx(stats.health, most * 0.6) and stats.armor == 0.0, [stats.health, most])
	_taken(1.0)
	t.check("small ones are as they are", is_equal_approx(stats.health, most * 0.6 - 1.0), stats.health)
	await _in("stuffed_coat", 6)
	most = stats.total_max_health()
	_taken(100000.0)
	t.check("at S it is less", is_equal_approx(stats.health, most * (1.0 - 0.4 / tiers[6].share_multiplier)), stats.health / most)
	player.statuses.clear()


func _test_first_hit() -> void:
	await _in("travellers_coat")
	var resisted: float = 1.0 - stats.total_physical_resistance()
	var first: float = _taken(10.0)
	var second: float = _taken(10.0)
	t.check("in the Traveller's Coat the first hit of a fight deals 35% less", is_equal_approx(first, 6.5 * resisted) and is_equal_approx(second, 10.0 * resisted), [first, second])
	await t.step(5 * 60 + 10)
	t.check("and again in the next", is_equal_approx(_taken(10.0), 6.5 * resisted), "")


func _test_slippery() -> void:
	await _in("greased_coat")
	stats.undying = true
	var before: float = stats.bonus(&"dodge_chance")
	var landed: int = 0
	var most: int = 0
	var dodges: Array[int] = [0]
	var count: Callable = func() -> void: dodges[0] += 1
	stats.dodged.connect(count)
	var ends: bool = true
	for i: int in 200:
		var dodged_before: int = dodges[0]
		_taken(1.0)
		var entry: Statuses.Running = _running(player, &"slippery")
		if dodges[0] > dodged_before:
			ends = ends and entry == null
			landed = 0
		else:
			landed += 1
			ends = ends and entry != null and entry.stacks == mini(landed, 5)
			most = maxi(most, entry.stacks if entry != null else 0)
			ends = ends and is_equal_approx(stats.bonus(&"dodge_chance"), before + 0.05 * mini(landed, 5))
	t.check("in the Greased Coat every hit that lands gives 5% dodge, up to five times, until one is dodged", ends and most == 5 and dodges[0] > 5, [most, dodges[0]])
	stats.dodged.disconnect(count)
	stats.undying = false
	items.clear()
	player.statuses.clear()
	await t.step(2)
	stats.take_hit(Hit.make(1.0, DamageType.Kind.PHYSICAL, player.global_position, null))
	t.check("without it nothing of it is left", not player.statuses.has(&"slippery"), "")


func _test_regrowth() -> void:
	await _in("bark_vest")
	var health: float = stats.total_max_health()
	var regen: float = stats.health_regen_rate()
	_taken(stats.armor * stats.total_armor_strength() + 50.0)
	var hurt: float = stats.health
	t.check("when the Bark Vest's armor breaks, it begins to heal", stats.armor == 0.0 and player.statuses.has(&"regrowth") and player.statuses.has(&"regrowth_spent"), "")
	await t.step(4 * 60 + 5)
	t.check("12% of the health over 4 s", absf(stats.health - hurt - health * 0.12 - regen * 4.1) < 0.6 and not player.statuses.has(&"regrowth"), [stats.health - hurt, health * 0.12])
	await t.step_until(func() -> bool: return stats.armor >= 1.0, 600)
	_taken(stats.armor * stats.total_armor_strength() + 1.0)
	t.check("then it rests for 20 s", stats.armor == 0.0 and not player.statuses.has(&"regrowth"), "")


func _test_status_resistance() -> void:
	items.clear()
	player.statuses.clear()
	await t.step(2)
	stats.reset()
	var stunned: StatusData = load("res://resources/statuses/stunned.tres") as StatusData
	var warmed: StatusData = load("res://resources/statuses/warmed.tres") as StatusData
	var spent: StatusData = load("res://resources/statuses/emblem_spent.tres") as StatusData
	var bonuses: StatBonuses = StatBonuses.new()
	bonuses.status_resistance = 1.0
	stats.set_bonuses(bonuses)
	player.statuses.apply(stunned)
	var short: float = _running(player, &"stunned").duration
	stats.set_bonuses(bonuses)
	player.statuses.apply(warmed)
	stats.set_bonuses(bonuses)
	player.statuses.apply(spent)
	t.check("100% status resistance halves harmful statuses, not good ones and not an effect's own rest", is_equal_approx(short, stunned.duration * 0.5)
		and is_equal_approx(_running(player, &"warmed").duration, warmed.duration) and is_equal_approx(_running(player, &"emblem_spent").duration, spent.duration), short)
	player.statuses.clear()
	player.refresh_stats()
	await _in("herbalists_apron")
	var labels: Array = CharacterSheet.rows(player).filter(func(row: CharacterSheet.Row) -> bool: return row.key == &"status_resistance").map(func(row: CharacterSheet.Row) -> String: return row.value)
	t.check("it is on the stats page", labels == ["10%"], labels)
	items.clear()
	player.statuses.clear()

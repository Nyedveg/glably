class_name Round32Tests
extends RefCounted
## Round 32: no poison at the start in the bog, the ritual's dais, dead enemies off the map, melee that reaches
## into the body, the Mace, the Tank's landings; the five map modes; arrows by gear score and pets worth double;
## six pieces of gear combined; ability ranges by Elasticity, magic abilities by Viscosity, the Spyglass, and
## what items grow with; the Trickster's marks; the Artist's familiars, and enemies that go for them; the
## Undying Beach's six enemies with their warnings, and the creative menu's list of enemies.

const GRAVEYARD: String = "res://scenes/maps/graveyard.tscn"
const ROOMS: String = "res://scenes/maps/graveyard/rooms/%s.tscn"
const ENEMIES: String = "res://scenes/enemies/%s.tscn"
## A field of its own for fights, and free ground for a room.
const FIELD: Vector3 = Vector3(-900.0, 0.0, 700.0)
const LONE: Vector3 = Vector3(-400.0, 0.0, -700.0)
const SPOT: Vector3 = Vector3(-30.0, 0.05, 40.0)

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
	items.clear()
	await _test_bog_start()
	await _test_dais()
	await _test_map()
	await _test_close_melee()
	_test_small_numbers()
	_test_scores()
	await _test_combine()
	_test_range_rules()
	await _test_throw_range()
	await _test_marks()
	_test_familiar_choice()
	await _test_familiar()
	await _test_familiar_fights()
	await _test_pirate()
	await _test_musketeer()
	await _test_cannoneer()
	await _test_bombardier()
	await _test_parrots()
	await _test_thief()
	await _test_enemy_list()
	items.clear()
	player.queue_class(&"assassin")
	await t.place(TestRunner.OPEN_GROUND)


# --- Helpers ---

func _field() -> BlockoutBox:
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(90.0, 2.0, 90.0)
	ground.position = FIELD + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(ground)
	return ground


func _add(file: String, at: Vector3) -> Enemy:
	var enemy: Enemy = (load(ENEMIES % file) as PackedScene).instantiate() as Enemy
	enemy.respawns = false
	enemy.position = at
	player.get_parent().add_child(enemy)
	enemy.reset_physics_interpolation()
	await t.step(2)
	return enemy


func _dummy(at: Vector3) -> Node3D:
	var dummy: Node3D = CombatTests.DUMMY_SCENE.instantiate() as Node3D
	dummy.position = at
	player.get_parent().add_child(dummy)
	return dummy


func _count(type: String) -> int:
	return player.get_parent().find_children("*", type, true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion()).size()


func _cast(tokens: Array[StringName]) -> void:
	t.input.cast = true
	await t.step(2)
	for token: StringName in tokens:
		await t.tap(token)
	t.input.cast = false
	await t.step(2)


# --- Fixes ---

func _test_bog_start() -> void:
	var map: Node = (load(GRAVEYARD) as PackedScene).instantiate()
	var start: Vector3 = (map.get_node("Spawn") as Node3D).position
	map.free()
	var bog: DungeonRoom = (load(ROOMS % "bog") as PackedScene).instantiate() as DungeonRoom
	# As the first room: its south door at the origin.
	bog.position = LONE + Vector3(0.0, 0.0, -24.0)
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(70.0, 2.0, 70.0)
	ground.position = bog.position + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(ground)
	player.get_parent().add_child(bog)
	await t.step(5)
	player.statuses.clear()
	player.set_spawn(Transform3D(Basis.IDENTITY, LONE + start))
	player.queue_respawn()
	var poisoned: bool = false
	for i: int in 60:
		await t.step(1)
		poisoned = poisoned or player.statuses.has(&"poisoned")
	t.check("starting in the bog one lands on the causeway, not poisoned", not poisoned and player.movement.motor.on_floor and player.global_position.y - LONE.y > 0.2, [poisoned, player.global_position.y])
	bog.queue_free()
	ground.queue_free()
	await t.place(SPOT)


func _test_dais() -> void:
	var room: DungeonRoom = (load(ROOMS % "ritual") as PackedScene).instantiate() as DungeonRoom
	room.position = LONE
	room.wakes_by_itself = false
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(70.0, 2.0, 70.0)
	ground.position = LONE + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(ground)
	player.get_parent().add_child(room)
	await t.step(2)
	var circle: MeshInstance3D = room.get_node("Ritual/Circle") as MeshInstance3D
	var path: BlockoutPatch = room.get_node("Path") as BlockoutPatch
	var top: float = circle.global_position.y + (circle.mesh as CylinderMesh).height * 0.5 - LONE.y
	await t.place(room.to_global(Vector3(0.0, 0.05, 9.0)))
	t.input.move = TestRunner.NORTH
	await t.step(70)
	t.input.release_all()
	var stood: float = player.global_position.y - LONE.y
	t.check("the ritual's circle is a dais above the path, and one walks up onto it", top > path.position.y + 0.2 and absf(stood - top) < 0.05, [top, stood])
	var skeleton: Enemy = await _add("skeleton", room.to_global(Vector3(0.0, 0.1, 12.0)))
	skeleton.sight = 40.0
	await t.place(room.to_global(Vector3(0.0, 0.4, -1.0)))
	var up: bool = await t.step_until(func() -> bool: return skeleton.global_position.y - LONE.y > top - 0.1, 300)
	t.check("enemies too", up, skeleton.global_position - LONE)
	skeleton.queue_free()
	room.queue_free()
	ground.queue_free()
	await t.place(SPOT)


func _test_map() -> void:
	var display: MapDisplay = player.get_parent().get_node("MapDisplay") as MapDisplay
	var press: InputEventAction = InputEventAction.new()
	press.action = &"map"
	press.pressed = true
	var seen: Array[Array] = []
	for i: int in 5:
		display._unhandled_input(press)
		seen.append([display.mode, display.view().visible, display.large_view().visible, display.overlay_view().visible])
		if display.mode == MapDisplay.Mode.LEFT or display.mode == MapDisplay.Mode.RIGHT:
			seen.back().append(display.overlay_view().position.x > 320.0)
	t.check("M goes from the minimap to the large map, a see-through one left, then right, none, and back", seen == [
		[MapDisplay.Mode.LARGE, false, true, false], [MapDisplay.Mode.LEFT, false, false, true, false], [MapDisplay.Mode.RIGHT, false, false, true, true],
		[MapDisplay.Mode.OFF, false, false, false], [MapDisplay.Mode.SMALL, true, false, false]], seen)
	t.check("the see-through one has no background", not display.overlay_view().has_background and display.overlay_view().opacity < 0.7, "")
	display.set_mode(MapDisplay.Mode.LARGE)
	var menu: EscapeMenu = player.get_parent().get_node("EscapeMenu") as EscapeMenu
	var escape: InputEventAction = InputEventAction.new()
	escape.action = &"menu"
	escape.pressed = true
	(player.get_parent().get_node("StartMenu") as StartMenu).visible = false
	menu._unhandled_input(escape)
	t.check("Escape opens the menu and leaves the map as it is", menu.visible and display.mode == MapDisplay.Mode.LARGE, "")
	menu.close()
	display.set_mode(MapDisplay.Mode.SMALL)
	var fallen: Enemy = await _add("skeleton", SPOT + Vector3(0.0, 0.1, -6.0))
	var shown: bool = MapView.is_marked(fallen)
	fallen._stats.take_damage(10000.0)
	t.check("what has fallen is off the map at once", shown and not MapView.is_marked(fallen), shown)
	fallen.queue_free()
	var overlay: CanvasLayer = (load("res://scenes/ui/debug_overlay.tscn") as PackedScene).instantiate() as CanvasLayer
	t.check("the debug text starts hidden", not overlay.visible, "")
	overlay.free()


func _test_close_melee() -> void:
	items.clear()
	await t.place(SPOT)
	items.wear("rapier")
	var missed: Array[float] = []
	for distance: float in [0.45, 0.8, 1.2, 1.8]:
		var dummy: Node3D = _dummy(SPOT + Vector3(0.0, -0.05, -distance))
		await t.step(2)
		t.input.attack = true
		await t.step(1)
		t.input.attack = false
		await t.step(40)
		if Stats.find_in(dummy).health >= 100.0:
			missed.append(distance)
		dummy.queue_free()
		await t.step(2)
	t.check("a Rapier hits who stands right in front, as well as who stands further off", missed.is_empty(), missed)
	var behind: Node3D = _dummy(SPOT + Vector3(0.0, -0.05, 1.3))
	await t.step(2)
	t.input.attack = true
	await t.step(1)
	t.input.attack = false
	await t.step(40)
	t.check("but nobody behind", Stats.find_in(behind).health == 100.0, Stats.find_in(behind).health)
	behind.queue_free()
	items.clear()
	await t.step(2)


func _test_small_numbers() -> void:
	var fresh: Stats = Stats.new()
	t.check("critical hits deal twice the damage", fresh.critical_damage == 2.0, fresh.critical_damage)
	fresh.free()
	var jump: ChargedJumpAction = load("res://resources/actions/charged_jump.tres") as ChargedJumpAction
	t.check("the Tank's hard landings grow twice as much with the drop", jump.landing_damage_per_speed == 2.0 and jump.upgrade_descriptions[1].contains("2 per m/s"), jump.landing_damage_per_speed)


# --- Scores and combining ---

func _test_scores() -> void:
	items.clear()
	var bug: ItemInstance = ItemInstance.create(ItemTests.load_item("pill_bug"))
	t.check("pets count double", absf(GearScore.of_item(bug) - 200.0) < 12.0, GearScore.of_item(bug))
	items.wear("short_sword", InventoryCommand.ANY_SLOT, 3)
	items.wear("shield", Equipment.Slot.WEAPON_LEFT, 3)
	var weak: ItemInstance = items.give("greatsword")
	var strong: ItemInstance = items.give("greatsword", 9)
	var before: float = GearScore.of_equipment(player.inventory.equipment)
	var after: float = player.inventory.preview_wearing(strong).gear_score
	t.check("a two-hander's arrow weighs both hands", ItemCard.upgrade_direction(weak, player) == -1 and ItemCard.upgrade_direction(strong, player) == 1 and after > before
		and is_equal_approx(GearScore.of_equipment(player.inventory.equipment), before), [before, after])
	items.clear()


func _of(id: String, rank: int, count: int) -> Array[ItemInstance]:
	var made: Array[ItemInstance] = []
	for i: int in count:
		made.append(ItemInstance.create(ItemTests.load_item(id), tiers[rank]))
	return made


func _odds_text(made: Array[ItemInstance]) -> String:
	var parts: PackedStringArray = []
	var odds: Dictionary[ItemQuality, float] = Merchant.combine_odds(made)
	for tier: ItemQuality in odds:
		parts.append("%s %d" % [tier.label, roundi(odds[tier] * 100.0)])
	return ", ".join(parts)


func _test_combine() -> void:
	t.check("a score of 100 is F, 117 E, between them in between", is_zero_approx(Merchant.tier_place(100.0)) and is_equal_approx(Merchant.tier_place(tiers[1].value * 100.0), 1.0)
		and absf(Merchant.tier_place((tiers[0].value + tiers[1].value) * 50.0) - 0.5) < 0.01, Merchant.tier_place(108.0))
	var plain: String = _odds_text(_of("leaf_pin", 0, 6))
	t.check("six of F give 75% E and 25% D", plain == "E 75, D 25", plain)
	var mixed: String = _odds_text(_of("leaf_pin", 0, 3) + _of("leaf_pin", 1, 3))
	t.check("better ones among them raise the odds", mixed.begins_with("E 2") and mixed.contains("D 7"), mixed)
	var pet: String = _odds_text(_of("leaf_pin", 0, 5) + _of("pill_bug", 0, 1))
	t.check("a pet does a lot", pet.begins_with("D"), pet)
	t.check("nothing is better than Void+", _odds_text(_of("leaf_pin", 12, 6)).begins_with("Void+ 100") and Merchant.trade_up_problem(_of("leaf_pin", 13, 6)) == "Nothing is better", _odds_text(_of("leaf_pin", 12, 6)))
	var gobshas: Merchant = (load("res://scenes/npcs/gobshas.tscn") as PackedScene).instantiate() as Merchant
	player.get_parent().add_child(gobshas)
	gobshas.global_position = SPOT + Vector3(1.5, 0.0, 0.0)
	await t.place(SPOT)
	var better: int = 0
	for i: int in 200:
		items.clear()
		var six: Array[ItemInstance] = []
		for j: int in 6:
			six.append(items.give("leaf_pin"))
		gobshas.handle(player, MerchantCommand.trade_up(gobshas, six))
		better += 1 if player.inventory.bag.items()[0].quality.rank == 2 else 0
	t.check("and over many trades it is so", better > 30 and better < 72, better)
	# A bag in which six single cells make no room for a large item.
	items.clear()
	var dropped: Array[ItemInstance] = []
	var listen: Callable = func(item: ItemInstance) -> void: dropped.append(item)
	player.inventory.dropped.connect(listen)
	var taken: Dictionary[ItemInstance, int] = {}
	while player.inventory.bag.find_space(ItemInstance.create(ItemTests.load_item("wizard_hat"))) != InventoryGrid.NO_CELL:
		items.give("wizard_hat")
	while player.inventory.bag.find_space(ItemInstance.create(ItemTests.load_item("leaf_pin"))) != InventoryGrid.NO_CELL:
		taken[items.give("leaf_pin")] = 1
	var big: ItemInstance = ItemInstance.create(ItemTests.load_item("pill_bug"))
	var gone: bool = player.inventory.exchange(taken, big, true)
	player.inventory.dropped.disconnect(listen)
	t.check("what does not fit even so lies at the feet, so a trade never fails for room", gone and dropped == [big], [gone, dropped.size()])
	for node: Node in player.get_tree().get_nodes_in_group(WorldItem.GROUP):
		node.queue_free()
	gobshas.queue_free()
	items.clear()
	await t.step(2)


# --- Abilities ---

func _test_range_rules() -> void:
	var config: AttributeConfig = load("res://resources/attribute_config.tres") as AttributeConfig
	var points: AttributeValues = AttributeValues.new()
	points.elasticity = 40.0
	t.check("40 Elasticity reach 20% further", is_equal_approx(config.bonuses_for(points).effect_range, 0.2), config.bonuses_for(points).effect_range)
	items.clear()
	items.wear("spyglass")
	t.check("the Spyglass 15%", absf(player.stats.bonus(&"effect_range") - 0.147) < 0.02, player.stats.bonus(&"effect_range"))
	var taunt: StatusSpell = load("res://resources/spells/taunt.tres") as StatusSpell
	t.check("spells reach as much further", is_equal_approx(taunt.reach_of(player), taunt.reach * player.stats.total_effect_range()) and taunt.reach_of(player) > taunt.reach * 1.1, taunt.reach_of(player))
	var flask: ProjectileData = load("res://resources/projectiles/poison_flask.tres") as ProjectileData
	var further: ProjectileData = flask.ranged(1.44)
	t.check("thrown ones fly further and leave more, and the original stays as it is", is_equal_approx(SpellDetails.range_of(further), SpellDetails.range_of(flask) * 1.44)
		and is_equal_approx(further.zone.radius, flask.zone.radius * 1.44) and is_equal_approx(flask.speed, 28.5) and flask.ranged(1.0) == flask, [SpellDetails.range_of(further), further.zone.radius])
	items.clear()


func _test_throw_range() -> void:
	items.clear()
	player.queue_class(&"assassin")
	await t.place(FIELD + Vector3(0.0, 60.0, 0.0), false)
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 30.0))
	var worn: ItemInstance = items.wear("poison_flask")
	items.wear("spyglass", InventoryCommand.ANY_SLOT, 13)
	var arc: ThrowArc = null
	for node: Node in player.get_parent().find_children("*", "ThrowArc", true, false) + player.find_children("*", "ThrowArc", true, false):
		arc = node as ThrowArc
	var attack: AttackData = (load("res://resources/spells/poison_flask.tres") as PrimeAttackSpell).attack
	player.combat.prime(attack, worn)
	t.input.look = Vector3(0.0, 0.35, -1.0).normalized()
	t.input.view = t.input.look
	await t.step(3)
	arc.trace(attack)
	var told: Vector3 = arc.landing
	var landed: Array[Vector3] = []
	var listen: Callable = func(projectile: Projectile) -> void: projectile.impacted.connect(func(point: Vector3, _victims: Array[Node3D]) -> void: landed.append(point))
	player.combat.projectile_launched.connect(listen)
	t.input.attack = true
	await t.step(1)
	t.input.attack = false
	await t.step(140)
	player.combat.projectile_launched.disconnect(listen)
	var puddle: float = 0.0
	for node: Node in player.get_parent().find_children("*", "GroundZone", true, false):
		puddle = (node as GroundZone).data.radius
		node.queue_free()
	t.check("a throw lands where its arc says, with more ability range too, and leaves the larger puddle", not landed.is_empty() and Vector2(landed[0].x - told.x, landed[0].z - told.z).length() < 0.6
		and puddle > 3.5, [told, landed, puddle])
	t.input.release_all()
	items.clear()
	ground.queue_free()
	await t.place(SPOT)


# --- The Trickster ---

func _marks_on(body: Node3D) -> int:
	return Statuses.find_in(body).stacks_of(&"marked", player)


func _throw_card(at: Node3D) -> void:
	player.stats.gloop = 100.0
	await _cast([InputActions.MOVE_RIGHT, InputActions.MOVE_UP])
	# From the hand, as the crosshair would: at arm's length it would pass beside otherwise.
	t.input.look = player.combat.muzzle_at(player.global_position, t.input.aim).direction_to(HitQuery.center_of(at))
	t.input.view = t.input.look
	t.input.attack = true
	await t.step(1)
	t.input.attack = false
	await t.step(30)


func _test_marks() -> void:
	t.use_config(TestRunner.neutral_config())
	player.queue_class(&"assassin")
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	items.clear()
	player.stats.critical_chance = -1.0
	items.wear("marked_deck")
	items.wear("dagger", Equipment.Slot.WEAPON_RIGHT)
	var near: Node3D = _dummy(FIELD + Vector3(0.0, 0.0, -1.2))
	var far: Node3D = _dummy(FIELD + Vector3(40.0, 0.0, 0.0))
	var walls: BlockoutBox = BlockoutBox.new()
	walls.size = Vector3(1.0, 6.0, 20.0)
	walls.position = FIELD + Vector3(20.0, 0.0, 0.0)
	await t.step(3)
	var speed: float = player.stats.total_attack_speed()
	await _throw_card(near)
	await _throw_card(near)
	var two: int = _marks_on(near)
	t.check("each card adds a mark", two == 2, two)
	t.check("and each mark out 5% attack speed", is_equal_approx(player.stats.total_attack_speed(), speed + 0.1) and player.statuses.has(&"streak"), player.stats.total_attack_speed())
	var before: float = Stats.find_in(near).health
	var hits: Array[DamageType.Kind] = []
	var listen: Callable = func(_amount: float, type: DamageType.Kind, _critical: bool) -> void: hits.append(type)
	Stats.find_in(near).damaged.connect(listen)
	t.input.attack = true
	await t.step(1)
	t.input.attack = false
	await t.step(25)
	Stats.find_in(near).damaged.disconnect(listen)
	t.check("a weapon hit sets off one of them, for arcane damage", _marks_on(near) == 1 and hits == [DamageType.Kind.PHYSICAL, DamageType.Kind.ARCANE] and Stats.find_in(near).health < before - 8.0, [_marks_on(near), hits])
	player.get_parent().add_child(walls)
	var mark: StatusData = load("res://resources/statuses/marked.tres") as StatusData
	for i: int in 3:
		var card: Hit = Hit.make(1.0, DamageType.Kind.ARCANE, player.global_position, player)
		card.status = mark
		Stats.find_in(far).take_hit(card)
	await t.step(2)
	var out: int = _marks_on(far) + _marks_on(near)
	var bonus: float = player.stats.total_attack_speed()
	var far_before: float = Stats.find_in(far).health
	player.stats.gloop = 100.0
	await _cast([InputActions.MOVE_RIGHT, InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT])
	await t.step(2)
	t.check("Call sets off every mark, 40 m away and behind a wall too", out == 4 and _marks_on(far) == 0 and _marks_on(near) == 0 and absf(far_before - Stats.find_in(far).health - 24.0) < 0.5,
		[out, far_before - Stats.find_in(far).health])
	t.check("and the streak is over", is_equal_approx(bonus, speed + 0.2) and is_equal_approx(player.stats.total_attack_speed(), speed) and not player.statuses.has(&"streak"), [bonus, player.stats.total_attack_speed()])
	for i: int in 14:
		Statuses.find_in(near).apply(mark, player)
	t.check("ten marks at most", _marks_on(near) == 10, _marks_on(near))
	player.stats.critical_chance = 0.0
	t.input.release_all()
	for node: Node in [near, far, walls, ground]:
		node.queue_free()
	items.clear()
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	await t.place(SPOT)


# --- The Artist ---

func _test_familiar_choice() -> void:
	var paint: PaintSpell = load("res://resources/spells/paint.tres") as PaintSpell
	var painted: PackedStringArray = []
	for quality: ItemQuality in tiers:
		painted.append(paint.familiar_of(quality).resource_path.get_file().get_basename())
	t.check("a spider up to C, an armadillo to SS, a bear from Triangle", painted == PackedStringArray(["spider", "spider", "spider", "spider", "armadillo", "armadillo", "armadillo", "armadillo",
		"bear", "bear", "bear", "bear", "bear", "bear"]), painted)
	var brush: ItemData = ItemTests.load_item("paintbrush")
	t.check("the brush may be found up to Void+, other gear to S", brush.top_rank() == tiers.size() - 1 and ItemTests.load_item("pact").top_rank() == ItemData.GEAR_TOP_RANK, brush.top_rank())


func _test_familiar() -> void:
	player.queue_class(&"caster")
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	items.clear()
	items.wear("paintbrush")
	player.stats.reset()
	player.stats.gloop = player.stats.total_max_gloop()
	await _cast([InputActions.MOVE_LEFT, InputActions.MOVE_LEFT, InputActions.MOVE_UP])
	var spider: Familiar = _painted()
	t.check("painting puts a creature beside its painter, on their side", spider != null and Stats.find_in(spider).team == player.stats.team and spider.is_in_group(Enemy.PREY)
		and not spider.is_in_group(MapView.TARGET_GROUP), spider)
	if spider == null:
		ground.queue_free()
		return
	await t.place(FIELD + Vector3(0.0, 0.05, -14.0))
	var came: bool = await t.step_until(func() -> bool: return spider.global_position.distance_to(player.global_position) < 4.0, 300)
	t.check("it comes along", came, spider.global_position.distance_to(player.global_position))
	player.queue_respawn()
	player.set_spawn(Transform3D(Basis.IDENTITY, FIELD + Vector3(0.0, 0.05, 40.0)))
	await t.step(6)
	player.global_position = FIELD + Vector3(0.0, 0.05, 40.0)
	await t.step(6)
	t.check("and is gone when left far behind", not is_instance_valid(spider) and _painted() == null, _count("Familiar"))
	player.stats.gloop = 200.0
	await _cast([InputActions.MOVE_LEFT, InputActions.MOVE_LEFT, InputActions.MOVE_UP])
	await t.step(2)
	t.check("another can be painted", _painted() != null and _count("Familiar") == 1, _count("Familiar"))
	items.clear()
	await t.step(3)
	t.check("without the brush it is gone", _painted() == null and _count("Familiar") == 0, _count("Familiar"))
	ground.queue_free()
	await t.place(SPOT)


## The last one painted, or null.
func _painted() -> Familiar:
	var all: Array[Familiar] = Familiar.all_of(player)
	return null if all.is_empty() else all.back()


func _paint(rank: int, at: Vector3) -> Familiar:
	items.clear()
	var brush: ItemInstance = items.wear("paintbrush", InventoryCommand.ANY_SLOT, rank)
	await t.step(1)
	(load("res://resources/spells/paint.tres") as PaintSpell).cast(player, brush)
	var made: Familiar = _painted()
	made.global_position = at
	made.reset_physics_interpolation()
	await t.step(2)
	return made


func _test_familiar_fights() -> void:
	player.queue_class(&"caster")
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	player.stats.undying = true
	for rank: int in [0, 4, 8]:
		var made: Familiar = await _paint(rank, FIELD + Vector3(1.5, 0.1, 0.0))
		var target: Enemy = await _add("skeleton_brute", FIELD + Vector3(0.0, 0.1, -6.0))
		target.speed = 0.0
		target.damage = 1.0
		player.stats.combat_left = 0.0
		target._stats.undying = true
		target.sight = 0.0
		await t.step(90)
		var calm: bool = target._stats.health == target._stats.total_max_health()
		player.stats.enter_combat()
		var fought: bool = await t.step_until(func() -> bool: return target._stats.health < target._stats.total_max_health(), 400)
		t.check("the %s fights only while its painter does, for them" % made.record_name, calm and fought and target._stats.get_last_attacker() == player, [calm, fought])
		if made is FamiliarBear:
			var roared: bool = await t.step_until(func() -> bool: return Statuses.find_in(target).has(&"taunted"), 700)
			t.check("the bear's roar makes enemies go for it", roared and target._find_target() == made, [roared, target._find_target()])
		target.queue_free()
		made.leave()
		await t.step(3)
	# An enemy goes for the nearer familiar, and can kill it.
	var spider: Familiar = await _paint(0, FIELD + Vector3(0.0, 0.1, -8.0))
	var skeleton: Enemy = await _add("skeleton", FIELD + Vector3(0.0, 0.1, -12.0))
	player.stats.combat_left = 0.0
	spider.keeper = player
	spider.speed = 0.0
	t.check("enemies go for familiars", skeleton._find_target() == spider, skeleton._find_target())
	var bitten: bool = await t.step_until(func() -> bool: return not is_instance_valid(spider) or Stats.find_in(spider).health < Stats.find_in(spider).total_max_health(), 300)
	if is_instance_valid(spider):
		Stats.find_in(spider).take_damage(100000.0)
	await t.step(40)
	t.check("who can be hurt, and fall", bitten and _painted() == null, bitten)
	skeleton.queue_free()
	player.stats.undying = false
	player.stats.reset()
	items.clear()
	ground.queue_free()
	await t.place(SPOT)


# --- The Undying Beach ---

func _test_pirate() -> void:
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	player.stats.reset()
	player.stats.undying = true
	var pirate: Enemy = await _add("skeleton_pirate", FIELD + Vector3(0.0, 0.1, -1.2))
	pirate.interval = 0.2
	pirate.windup = 0.05
	var bled: bool = await t.step_until(func() -> bool: return player.statuses.has(&"bleeding"), 900)
	var weapon: Node = pirate.get_node("Pivot/Model/Hips/Torso/ShoulderRight/ElbowRight/HandRight/Weapon")
	t.check("a pirate's cutlass may make you bleed, and it dashes", bled and pirate.status_chance < 1.0 and pirate.dash_speed > 0.0 and weapon.scene_file_path.ends_with("cutlass.tscn"), bled)
	pirate.queue_free()
	player.statuses.clear()
	player.stats.undying = false
	player.stats.reset()
	ground.queue_free()
	await t.place(SPOT)


func _test_musketeer() -> void:
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	player.stats.reset()
	var musketeer: SkeletonMusketeer = await _add("skeleton_musketeer", FIELD + Vector3(0.0, 0.1, -12.0)) as SkeletonMusketeer
	var aiming: bool = await t.step_until(func() -> bool: return musketeer._hit_in >= 0.0, 120)
	var lines: int = _count("AimLine")
	var line: AimLine = musketeer._line
	var thin: float = line.width()
	var health: float = player.stats.health
	var ticks: int = 0
	while musketeer._hit_in > musketeer.lock_time and ticks < 120:
		await t.step(1)
		ticks += 1
	var thick: float = line.width()
	# Aside at the last moment: it no longer follows.
	player.global_position += Vector3(2.5, 0.0, 0.0)
	var locked: Vector3 = musketeer.aim
	while musketeer._hit_in >= 0.0 and ticks < 120:
		await t.step(1)
		ticks += 1
	t.check("a musketeer aims for a second with a line that gets thicker", aiming and lines == 1 and absi(ticks - 60) <= 3 and thick > thin * 2.0, [aiming, lines, ticks, thin, thick])
	t.check("which stays put at the end: stepping aside then is enough", musketeer.aim == locked and player.stats.health == health, [locked, health - player.stats.health])
	var hit: bool = await t.step_until(func() -> bool: return player.stats.health < health, 400)
	t.check("standing still is not", hit, player.stats.health)
	await t.step_until(func() -> bool: return musketeer._hit_in > 0.5, 400)
	musketeer._stats.take_damage(10000.0)
	await t.step(3)
	t.check("knocked out it takes its line along", _count("AimLine") == 0, _count("AimLine"))
	musketeer.queue_free()
	player.stats.reset()
	ground.queue_free()
	await t.place(SPOT)


func _test_cannoneer() -> void:
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	player.stats.reset()
	player.stats.undying = true
	var cannoneer: SkeletonCannoneer = await _add("skeleton_cannoneer", FIELD + Vector3(0.0, 0.1, -15.0)) as SkeletonCannoneer
	await t.step_until(func() -> bool: return cannoneer._hit_in >= 0.0, 120)
	await t.step(5)
	var way: PackedVector3Array = cannoneer._way_of_shot()
	var end: Vector3 = way[way.size() - 1]
	t.check("a cannoneer shows the ball's arc and a circle where it ends, at its target", _count("AimLine") == 1 and _count("Telegraph") == 1 and way.size() > 5
		and Vector2(end.x - player.global_position.x, end.z - player.global_position.z).length() < 1.0, [way.size(), end - player.global_position])
	var damage: Array[float] = []
	var listen: Callable = func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: damage.append(amount)
	player.stats.damaged.connect(listen)
	var shot: bool = await t.step_until(func() -> bool: return not damage.is_empty(), 160)
	player.stats.damaged.disconnect(listen)
	await t.step(2)
	t.check("then the ball bursts there, hard, and throws", shot and damage[0] > 18.0 and player.velocity.length() > 2.0, [damage, player.velocity])
	t.check("and no second circle comes after the first", _count("Telegraph") == 0, _count("Telegraph"))
	cannoneer.queue_free()
	player.stats.undying = false
	player.stats.reset()
	ground.queue_free()
	await t.place(SPOT)


func _test_bombardier() -> void:
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	player.stats.reset()
	player.stats.undying = true
	var bomb: SkeletonBombardier = await _add("skeleton_bombardier", FIELD + Vector3(0.0, 0.1, -9.0)) as SkeletonBombardier
	var lit: bool = await t.step_until(func() -> bool: return bomb.phase == SkeletonBombardier.Phase.FUSE, 200)
	var ticks: int = 0
	var moved: float = 0.0
	await t.step(15)
	while bomb.phase == SkeletonBombardier.Phase.FUSE and ticks < 120:
		moved = maxf(moved, Vector2(bomb.velocity.x, bomb.velocity.z).length())
		await t.step(1)
		ticks += 1
	var hurt: Array[float] = []
	var listen: Callable = func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: hurt.append(amount)
	player.stats.damaged.connect(listen)
	var burst: bool = await t.step_until(func() -> bool: return bomb.is_down(), 80)
	t.check("a bombardier stops near you for a second, then leaps and blows up", lit and absi(ticks + 15 - 60) <= 3 and moved < 1.0 and burst and not hurt.is_empty(), [lit, ticks, moved, burst, hurt])
	player.stats.damaged.disconnect(listen)
	bomb.queue_free()
	await t.place(FIELD + Vector3(0.0, 0.05, 30.0))
	var first: SkeletonBombardier = await _add("skeleton_bombardier", FIELD + Vector3(0.0, 0.1, -20.0)) as SkeletonBombardier
	var second: SkeletonBombardier = await _add("skeleton_bombardier", FIELD + Vector3(2.0, 0.1, -20.0)) as SkeletonBombardier
	var friend: Enemy = await _add("skeleton_brute", FIELD + Vector3(-1.5, 0.1, -20.0))
	first._stats.take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, Stats.NO_SOURCE, player))
	await t.step(3)
	t.check("knocked out it blows up too, hurts its friends, and sets off the next one", first.is_down() and friend._stats.health < friend._stats.total_max_health()
		and second._stats.health < second._stats.total_max_health(), [friend._stats.health, second._stats.health])
	t.check("a friend hurt so does not turn on it", friend._find_target() != second and friend._find_target() != first, friend._find_target())
	for enemy: Enemy in [first, second, friend]:
		enemy.queue_free()
	player.stats.undying = false
	player.stats.reset()
	ground.queue_free()
	await t.place(SPOT)


func _test_parrots() -> void:
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	player.stats.reset()
	player.stats.undying = true
	var layout: DungeonLayout = DungeonLayout.new()
	layout.scaling = load("res://resources/dungeons/graveyard_scaling.tres") as DungeonScaling
	var choices: Array[PackedScene] = [load(ENEMIES % "undead_parrot") as PackedScene]
	layout.add_enemy(choices, FIELD + Vector3(0.0, 0.5, -10.0), player.get_parent())
	await t.step(2)
	var flock: Array[Node] = player.get_parent().find_children("*", "UndeadParrot", true, false)
	t.check("parrots come five at a time", flock.size() == 5, flock.size())
	await t.step(240)
	var heights: Array[float] = []
	var near: int = 0
	for node: Node in flock:
		var bird: UndeadParrot = node as UndeadParrot
		heights.append(snappedf(bird.global_position.y, 0.1))
		near += 1 if bird._flat_to(player).length() < 2.5 else 0
	t.check("they float over the ground to their target and peck", heights.min() > 0.2 and heights.max() < 2.6 and near >= 4 and player.stats.is_in_combat(), [heights, near])
	var parrot: UndeadParrot = flock[0] as UndeadParrot
	parrot.throw(Vector3(12.0, 4.0, 0.0))
	await t.step(90)
	t.check("a throw does not leave them drifting", not parrot._thrown and parrot.global_position.y < 6.0, [parrot._thrown, parrot.global_position.y])
	for node: Node in flock:
		node.queue_free()
	layout.free()
	player.stats.undying = false
	player.stats.reset()
	ground.queue_free()
	await t.place(SPOT)


func _test_thief() -> void:
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	items.clear()
	player.stats.reset()
	player.stats.undying = true
	var worn: ItemInstance = items.wear("short_sword")
	var pin: ItemInstance = items.give("leaf_pin", 4)
	var thief: SkeletonThief = await _add("skeleton_thief", FIELD + Vector3(0.0, 0.1, -3.0)) as SkeletonThief
	var robbed: bool = await t.step_until(func() -> bool: return thief.is_fleeing(), 300)
	t.check("a thief's hit takes an item out of the bag, never what is worn", robbed and thief.loot == pin and player.inventory.bag.items().is_empty() and player.inventory.equipment.slot_of(worn) >= 0, [robbed, thief.loot])
	var near: float = thief.global_position.distance_to(player.global_position)
	await t.step(120)
	t.check("then it runs", thief.global_position.distance_to(player.global_position) > near + 5.0, [near, thief.global_position.distance_to(player.global_position)])
	thief._stats.take_damage(10000.0)
	await t.step(2)
	var lying: Array[Node] = player.get_tree().get_nodes_in_group(WorldItem.GROUP).filter(func(node: Node) -> bool: return (node as WorldItem).item == pin)
	t.check("knocked out it drops it", lying.size() == 1 and thief.loot == null, lying.size())
	for node: Node in lying:
		node.queue_free()
	thief.queue_free()
	items.give("leaf_pin")
	var second: SkeletonThief = await _add("skeleton_thief", player.global_position + Vector3(0.0, 0.1, -1.0)) as SkeletonThief
	await t.step_until(func() -> bool: return second.is_fleeing(), 300)
	second.escape_left = 0.2
	await t.step(20)
	t.check("after a while it is gone with it", not is_instance_valid(second) and player.inventory.bag.items().is_empty() and player.get_tree().get_nodes_in_group(WorldItem.GROUP).is_empty(), is_instance_valid(second))
	items.clear()
	var third: SkeletonThief = await _add("skeleton_thief", player.global_position + Vector3(0.0, 0.1, -1.0)) as SkeletonThief
	await t.step(120)
	t.check("an empty bag leaves it nothing to run with", not third.is_fleeing(), third.loot)
	third.queue_free()
	player.stats.undying = false
	player.stats.reset()
	ground.queue_free()
	await t.place(SPOT)


func _test_enemy_list() -> void:
	var creative: CreativeMenu = player.get_parent().get_node("CreativeLayer/CreativeMenu") as CreativeMenu
	var names: Array = creative.enemies.keys()
	t.check("F9 lists every enemy", names.size() == 12 and "Skeleton Thief" in names and "Undead Parrot" in names and "Skeleton Cannoneer" in names, names)
	creative.choose_tab(CreativeMenu.TAB_NAMES.size() - 1)
	t.check("on a tab of its own", creative.shows_enemies() and creative.shown_items().is_empty(), creative.tab)
	creative.call_enemy(creative.enemies["Undead Parrot"])
	await t.step(3)
	var flock: Array[Node] = player.get_parent().find_children("*", "UndeadParrot", true, false)
	t.check("and puts them on the map, five parrots at once", flock.size() == 5, flock.size())
	for node: Node in flock:
		node.queue_free()
	creative.choose_tab(0)
	await t.step(2)

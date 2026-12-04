class_name Round27Tests
extends RefCounted
## Round 27, stage A: every trinket gives three stats at Void, the Rainbow Marble, effects written out on
## cards, the Undying Emblem, the Fizzy Cork, the status upgrades (Hellfire, Infection, Bloodletting),
## the casters' rare drop, the Budget Phylactery's flames and the open coffin. Stage B: thirteen hats,
## cheaper spells and slower falls, the Hardhat's resistance, gear stopping at S.

## Free ground, away from the rest.
const SPOT: Vector3 = Vector3(-30.0, 0.05, 40.0)
const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")
const SKELETON: PackedScene = preload("res://scenes/enemies/skeleton.tscn")

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	items.clear()
	_test_three_stats()
	_test_rainbow_marble()
	_test_written_cards()
	await _test_emblem()
	await _test_fizzy_cork()
	await _test_upgrades()
	await _test_infection()
	await _test_bloodletting()
	_test_drops()
	_test_looks()
	_test_hats()
	await _test_wizard_hat()
	await _test_propeller_hat()
	_test_hardhat()
	_test_s_cap()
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
	player.statuses.clear()


func _add(scene: PackedScene, offset: Vector3) -> Node3D:
	var made: Node3D = scene.instantiate() as Node3D
	made.position = SPOT + offset
	player.get_parent().add_child(made)
	made.reset_physics_interpolation()
	return made


## A skeleton that lies still under the ground.
func _still_skeleton(offset: Vector3) -> Enemy:
	var skeleton: Enemy = SKELETON.instantiate() as Enemy
	skeleton.dormant = true
	skeleton.respawns = false
	skeleton.position = SPOT + offset
	player.get_parent().add_child(skeleton)
	return skeleton


func _status(id: String) -> StatusData:
	return load("res://resources/statuses/%s.tres" % id) as StatusData


func _test_three_stats() -> void:
	var top: ItemQuality = ItemQuality.all()[13]
	var few: Array[String] = []
	var count: int = 0
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData
		if data == null or data.kind != ItemData.Kind.ACCESSORY:
			continue
		count += 1
		var bonuses: StatBonuses = ItemInstance.create(data, data.boss_tier if data.boss_tier != null else top).bonuses()
		if bonuses == null or bonuses.describe().size() < 3:
			few.append(data.id)
	t.check("every trinket gives at least three different stats at its best", count >= 20 and few.is_empty(), [count, few])
	t.check("the one-attribute trinkets are gone", not ResourceLoader.exists(ItemTests.ITEM_FOLDER + "bouncy_ball.tres") and not ResourceLoader.exists(ItemTests.ITEM_FOLDER + "pebble.tres"), "")


func _test_rainbow_marble() -> void:
	var marble: ItemData = ItemTests.load_item("rainbow_marble")
	var low: StatBonuses = ItemInstance.create(marble).bonuses()
	var top: ItemQuality = ItemQuality.all()[13]
	var high: StatBonuses = ItemInstance.create(marble, top).bonuses()
	var even: bool = true
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		even = even and absf(low.attribute(kind) - 22.0 / 30.0) < 0.01 and absf(high.attribute(kind) - 22.0 / 30.0 * (top.multiplier + top.secondary + top.tertiary)) < 0.05
	t.check("the Rainbow Marble gives some of every attribute, and more at higher tiers", even and low.describe().size() == 6, [low.describe(), high.describe()])


func _test_written_cards() -> void:
	var drum: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("war_drum"), ItemQuality.all()[3]), player)
	var fight: float = ItemInstance.create(ItemTests.load_item("war_drum"), ItemQuality.all()[3]).bonuses().fight_damage
	var said: String = "Up to +%d%% physical damage, growing over 10 s of fighting." % roundi(fight * 100.0)
	t.check("the War Drum's card says what it does in a whole sentence, with its number", said in drum.effect_lines and drum.row(StatBonuses.NAMES[&"fight_damage"]) == null, drum.effect_lines)
	var gloves: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("barbed_gloves")), player)
	t.check("so do the gloves", gloves.effect_lines[-1] == "Critical hits apply Bleeding.", gloves.effect_lines)
	var emblem: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("undying_emblem")), player)
	t.check("and the effect trinkets theirs", emblem.effect_lines.size() == 1 and "10 minutes" in emblem.effect_lines[0], emblem.effect_lines)


func _test_emblem() -> void:
	await _as(&"assassin", 1)
	var stats: Stats = player.stats
	items.wear("undying_emblem", InventoryCommand.ANY_SLOT, 3)
	stats.reset()
	var most: float = stats.total_max_health()
	stats.take_damage(most * 2.0)
	t.check("the Undying Emblem turns a deadly hit into half of the health", not stats.is_dead() and is_equal_approx(stats.health, most * 0.5)
		and player.statuses.has(&"emblem_spent") and is_equal_approx(player.statuses.all()[0].duration, 600.0), [stats.health, most])
	items.clear()
	items.wear("undying_emblem", InventoryCommand.ANY_SLOT, 3)
	stats.reset()
	stats.take_damage(most * 0.95)
	t.check("then rests for 10 minutes, worn anew or not", player.statuses.has(&"emblem_spent") and is_equal_approx(stats.health, most * 0.05), stats.health)
	player.statuses.clear()
	stats.reset()
	stats.take_damage(most * 0.95)
	t.check("rested, it also catches a hit that leaves under 10%", is_equal_approx(stats.health, most * 0.55), stats.health)
	items.clear()
	player.statuses.clear()
	stats.reset()
	t.check("and does nothing when not worn", not stats.last_stand.is_valid(), "")


func _test_fizzy_cork() -> void:
	await _as(&"assassin", 1)
	items.wear("fizzy_cork", InventoryCommand.ANY_SLOT, 3)
	var prey: Enemy = _still_skeleton(Vector3(0.0, 0.0, 30.0))
	await t.step(2)
	Stats.find_in(prey).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	var fizzy: Array[Statuses.Running] = player.statuses.all().filter(func(entry: Statuses.Running) -> bool: return entry.status.id == &"fizzy")
	t.check("the Fizzy Cork makes its wearer Fizzy with every kill, longer at higher tiers", fizzy.size() == 1
		and is_equal_approx(fizzy[0].duration, 10.0 * 0.5 * ItemQuality.all()[3].multiplier), fizzy.map(func(entry: Statuses.Running) -> float: return entry.duration))
	items.clear()
	player.statuses.clear()
	if is_instance_valid(prey):
		prey.queue_free()
	await t.step(2)


func _test_upgrades() -> void:
	await _as(&"assassin", 1)
	var target: Enemy = _still_skeleton(Vector3(0.0, 0.0, 30.0))
	await t.step(2)
	var statuses: Statuses = Statuses.find_in(target)
	var wrong: Array[String] = []
	for upgrade: Array in [["brimstone", "burning", &"hellfire"], ["plague_bell", "poisoned", &"infected"], ["bloodstone", "bleeding", &"bloodletting"]]:
		items.clear()
		items.wear(upgrade[0])
		statuses.clear()
		statuses.apply(_status(upgrade[1]), player)
		var given: StringName = statuses.all()[0].status.id if not statuses.all().is_empty() else &""
		statuses.clear()
		statuses.apply(_status(upgrade[1]), target)
		var by_other: StringName = statuses.all()[0].status.id if not statuses.all().is_empty() else &""
		if given != upgrade[2] or by_other != StringName(upgrade[1]):
			wrong.append("%s: %s, %s" % [upgrade[0], given, by_other])
	t.check("Brimstone, the Plague Bell and the Bloodstone turn what their wearer gives into Hellfire, Infection and Bloodletting", wrong.is_empty(), wrong)
	statuses.clear()
	items.clear()
	items.wear("brimstone")
	items.wear("ember_gloves", InventoryCommand.ANY_SLOT, 6)
	# The gloves' added fire would knock it out before a burn comes up, on some seeds.
	Stats.find_in(target).undying = true
	var hellfire: bool = false
	for i: int in 60:
		var hit: Hit = Hit.make(1.0, DamageType.Kind.PHYSICAL, SPOT, player, true)
		player.combat._add_status(hit, AttackData.new())
		Stats.find_in(target).take_hit(hit)
		hellfire = hellfire or statuses.has(&"hellfire")
	t.check("whatever gives it, the gloves too; Hellfire burns three times as hard", hellfire and not statuses.has(&"burning")
		and is_equal_approx(_status("hellfire").damage, _status("burning").damage * 3.0), "")
	statuses.clear()
	items.clear()
	target.queue_free()
	await t.step(2)


func _test_infection() -> void:
	await _as(&"assassin", 1)
	var first: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -6.0))
	var near: Node3D = _add(DUMMY, Vector3(1.4, 0.0, -6.0))
	var far: Node3D = _add(DUMMY, Vector3(9.0, 0.0, -6.0))
	await t.step(2)
	Statuses.find_in(first).apply(_status("infected"), player)
	await t.step(40)
	t.check("Infection passes to enemies near the infected", Statuses.find_in(near).has(&"infected") and not Statuses.find_in(far).has(&"infected"), "")
	await t.step(6 * 60)
	t.check("and a crowd keeps it going", Statuses.find_in(first).has(&"infected") and Statuses.find_in(near).has(&"infected"), "")
	for dummy: Node3D in [first, near, far]:
		Statuses.find_in(dummy).clear()
		dummy.queue_free()
	await t.step(2)


func _test_bloodletting() -> void:
	await _as(&"assassin", 1)
	var big: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -6.0))
	var small: Node3D = _add(DUMMY, Vector3(3.0, 0.0, -6.0))
	await t.step(2)
	var portions: Dictionary[Node3D, float] = {}
	for pair: Array in [[big, 1000.0], [small, 20.0]]:
		var stats: Stats = Stats.find_in(pair[0])
		stats.max_health = pair[1]
		stats.reset()
		var dummy: Node3D = pair[0]
		stats.damaged.connect(func(amount: float, _type: DamageType.Kind, _critical: bool) -> void:
			if not portions.has(dummy):
				portions[dummy] = amount)
		Statuses.find_in(dummy).apply(_status("bloodletting"), player)
	await t.step(40)
	t.check("Bloodletting takes 5% of current health a second, never less than a bleed's 3", is_equal_approx(portions.get(big, 0.0), 1000.0 * 0.05 * 0.5)
		and is_equal_approx(portions.get(small, 0.0), 3.0 * 0.5), portions.values())
	for dummy: Node3D in [big, small]:
		Statuses.find_in(dummy).clear()
		dummy.queue_free()
	await t.step(2)


func _test_drops() -> void:
	var caster: Enemy = (load("res://scenes/enemies/skeleton_caster.tscn") as PackedScene).instantiate() as Enemy
	var rares: LootDropper = caster.get_node_or_null("RareDropper") as LootDropper
	t.check("Skeleton Casters rarely drop the Undying Emblem", rares != null and rares.table.entries.size() == 1 and rares.table.entries[0].item.id == &"undying_emblem"
		and rares.table.amount <= 0.05, "")
	caster.free()
	var common: Array[StringName] = []
	for entry: LootEntry in (load("res://resources/loot/dummy_loot.tres") as LootTable).entries:
		common.append(entry.item.id)
	t.check("the new trinkets drop from the common table, the emblem not", [&"rainbow_marble", &"fizzy_cork", &"brimstone", &"plague_bell", &"bloodstone"].all(
		func(id: StringName) -> bool: return id in common) and not &"undying_emblem" in common, "")


func _test_looks() -> void:
	var phylactery: Node3D = (load("res://scenes/items/budget_phylactery.tscn") as PackedScene).instantiate() as Node3D
	var flames: int = 0
	for child: Node in phylactery.get_children():
		var mesh: CylinderMesh = (child as MeshInstance3D).mesh as CylinderMesh if child is MeshInstance3D else null
		if mesh != null and mesh.top_radius == 0.0:
			flames += 1
	var orb: SphereMesh = (phylactery.get_child(0) as MeshInstance3D).mesh as SphereMesh
	t.check("the Budget Phylactery is a small orb ringed with flames", orb != null and orb.radius < 0.1 and flames >= 6, flames)
	phylactery.free()
	var coffin: Node3D = (load("res://scenes/props/graveyard/coffin.tscn") as PackedScene).instantiate() as Node3D
	var inside: MeshInstance3D = coffin.get_node_or_null("Inside") as MeshInstance3D
	t.check("the coffin is open walls round a low dark floor, so nothing lies on top of anything", coffin.get_node_or_null("Box") == null and inside != null
		and inside.position.y + (inside.mesh as BoxMesh).size.y * 0.5 < 0.1, "")
	coffin.free()


# --- Stage B: hats and the S cap ---

const HATS: Array[String] = ["wizard_hat", "propeller_hat", "hardhat", "cowboy_hat", "viking_helm", "crown", "chefs_hat", "top_hat", "beanie", "tricorn",
	"iron_helm", "flower_crown", "jesters_cap"]


func _test_hats() -> void:
	var common: Array[StringName] = []
	for entry: LootEntry in (load("res://resources/loot/dummy_loot.tres") as LootTable).entries:
		common.append(entry.item.id)
	var wrong: Array[String] = []
	for id: String in HATS:
		var data: ItemData = ItemTests.load_item(id)
		if data == null or data.kind != ItemData.Kind.HAT or data.grid_size != Vector2i(2, 2) or data.bonuses.max_armor <= 0.0 or not StringName(id) in common or data.model == null:
			wrong.append(id)
	t.check("thirteen new hats, each with armor first, all dropping from the common table", wrong.is_empty(), wrong)
	var card: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("wizard_hat")), player)
	t.check("the Wizard Hat's card says spells cost less", card.effect_lines.size() == 1 and card.effect_lines[0].begins_with("Spells cost ") and card.row("Armor") != null, card.effect_lines)


func _test_wizard_hat() -> void:
	await _as(&"caster", 1)
	var stats: Stats = player.stats
	items.wear("scroll_of_fireball")
	var paid: Array[float] = []
	for hat: bool in [false, true]:
		if hat:
			items.wear("wizard_hat", InventoryCommand.ANY_SLOT, 3)
		stats.reset()
		stats.gloop_regen = 0.0
		var before: float = stats.gloop
		t.input.cast = true
		await t.step(2)
		for key: StringName in [InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_LEFT]:
			await t.tap(key)
		t.input.cast = false
		await t.step(2)
		paid.append(before - stats.gloop)
		await t.step(40)
		if not hat:
			items.wear("scroll_of_fireball")
	var discount: float = stats.bonus(&"spell_discount")
	t.check("with the Wizard Hat a real cast costs that much less gloop", discount > 0.05 and absf(paid[0] - 25.0) < 0.5 and absf(paid[1] - 25.0 * (1.0 - discount)) < 0.5, [discount, paid])
	items.clear()
	stats.reset()


## How far the player falls in [param ticks] from high above open ground.
func _fall(ticks: int) -> float:
	await t.place(TestRunner.OPEN_GROUND + Vector3.UP * 30.0, false)
	var start: float = player.global_position.y
	await t.step(ticks)
	return start - player.global_position.y


func _test_propeller_hat() -> void:
	await _as(&"assassin", 1)
	var plain: float = await _fall(50)
	items.wear("propeller_hat", InventoryCommand.ANY_SLOT, 3)
	var slow: float = player.stats.bonus(&"slow_fall")
	var floated: float = await _fall(50)
	t.check("the Propeller Hat makes falls slower", slow > 0.05 and is_equal_approx(player.movement.motor.fall_multiplier, 1.0 - slow) and floated < plain * 0.95, [slow, plain, floated])
	items.clear()
	await t.place(SPOT)


func _test_hardhat() -> void:
	var plain: StatBonuses = ItemInstance.create(ItemTests.load_item("hardhat"), ItemQuality.all()[3]).bonuses()
	t.check("the Hardhat gives physical resistance, not the reserved damage reduction", plain.physical_resistance > 0.0 and is_zero_approx(plain.damage_reduction), plain.describe())


func _test_s_cap() -> void:
	var table: LootTable = LootTable.new()
	for id: String in ["cowboy_hat", "leaf_pin"]:
		var entry: LootEntry = LootEntry.new()
		entry.item = ItemTests.load_item(id)
		table.entries.append(entry)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 3
	var best: Dictionary[StringName, int] = {&"cowboy_hat": 0, &"leaf_pin": 0}
	for i: int in 400:
		var item: ItemInstance = table.roll_one(random, 40.0)
		best[item.data.id] = maxi(best[item.data.id], item.quality.rank)
	t.check("gear drops at S at most, accessories higher", best[&"cowboy_hat"] == ItemData.GEAR_TOP_RANK and best[&"leaf_pin"] > ItemData.GEAR_TOP_RANK, best)
	var top: ItemQuality = ItemQuality.all()[ItemData.GEAR_TOP_RANK]
	var hats: Array[ItemInstance] = []
	for i: int in 6:
		hats.append(ItemInstance.create(ItemTests.load_item("cowboy_hat"), top))
	var gobshas: Merchant = (load("res://scenes/npcs/gobshas.tscn") as PackedScene).instantiate() as Merchant
	var above: ItemQuality = Merchant.combine_odds(hats).keys()[0]
	var wrong: Array[StringName] = []
	for i: int in 200:
		var made: ItemData = gobshas._pick_gear(above)
		if made == null or made.top_rank() < above.rank:
			wrong.append(made.id if made != null else &"")
	t.check("S gear is combined into what exists above S: accessories and the Paintbrush", above.rank > top.rank and wrong.is_empty(), [above.label, wrong])
	gobshas.free()
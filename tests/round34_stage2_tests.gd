class_name Round34Stage2Tests
extends RefCounted
## Round 34, stage 2: letters, the Blacksmith's melting and tempering, Gobshas's wheel, going down sooner
## each time, reviving that draws enemies, enemies that rest less with friends, rarer special drops.

const FIELD: Vector3 = Vector3(700.0, 0.0, 400.0)
const SKELETON: PackedScene = preload("res://scenes/enemies/skeleton.tscn")

var t: TestRunner
var items: ItemTests
var player: Player
var tiers: Array[ItemQuality]
var smith: Merchant


func _init(runner: TestRunner) -> void:
	t = runner
	player = t.player
	items = ItemTests.new(runner)
	tiers = ItemQuality.all()


func run() -> void:
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(110.0, 2.0, 110.0)
	ground.position = FIELD + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(ground)
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	smith = (load("res://scenes/npcs/blacksmith.tscn") as PackedScene).instantiate() as Merchant
	player.get_parent().add_child(smith)
	smith.global_position = FIELD + Vector3(1.5, 0.0, 0.0)
	await t.step(2)
	_test_letters()
	_test_melt()
	_test_temper()
	_test_commands()
	await _test_wheel()
	smith.queue_free()
	items.clear()
	await _test_down_times()
	await _test_revive_draws()
	await _test_pace()
	_test_drop_rates()
	ground.queue_free()
	await t.step(2)


func _letters(rank: int, count: int) -> ItemInstance:
	var made: ItemInstance = ItemInstance.create(smith.letter, tiers[rank])
	made.count = count
	player.inventory.pick_up(made)
	return made


func _special(data: ConsumableData, count: int) -> void:
	var made: ItemInstance = ItemInstance.create(data)
	made.count = count
	player.inventory.pick_up(made)


## Counts what lies in the bag of an item, by tier ("letter C": 4).
func _bag() -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {}
	for item: ItemInstance in player.inventory.bag.items():
		var key: String = "%s %s" % [item.data.id, item.quality.label] if item.has_tier() else String(item.data.id)
		found[key] = found.get(key, 0) + item.count
	return found


func _pixels(glyph: String) -> int:
	return PixelFont.GLYPHS[glyph].count("#")


# --- Letters ---

func _test_letters() -> void:
	items.clear()
	var c: ItemInstance = ItemInstance.create(smith.letter, tiers[3])
	var omega: ItemInstance = ItemInstance.create(smith.omega_letter, tiers[5])
	t.check("a letter keeps its tier and is named by it; an Ω letter has no tier", c.has_tier() and c.title() == "C Letter"
		and not omega.has_tier() and omega.quality == ItemQuality.lowest() and omega.title() == "Ω Letter", [c.title(), omega.title()])
	_letters(3, 2)
	_letters(3, 3)
	_letters(2, 1)
	t.check("letters of a tier stack, other tiers apart", _bag() == {"letter C": 5, "letter D": 1} and player.inventory.bag.items().size() == 2, _bag())
	var lone: ItemInstance = ItemInstance.create(smith.letter, tiers[0])
	player.inventory.pick_up(lone)
	player.interactor._to_hotbar(lone)
	var refused: Array[String] = []
	var listen: Callable = func(text: String) -> void: refused.append(text)
	player.inventory.message.connect(listen)
	var used: bool = player.hotbar.use_item(lone.uid)
	player.inventory.message.disconnect(listen)
	t.check("a letter picked up stays in the bag, and using it only says where it goes", player.inventory.equipment.slot_of(lone) < 0
		and not used and refused == [Hotbar.SCRAP_HINT], [player.inventory.equipment.slot_of(lone), refused])
	var models: Array[int] = []
	for made: ItemInstance in [c, omega, ItemInstance.create(smith.letter, tiers[8]), ItemInstance.create(smith.letter, tiers[7])]:
		var model: Node3D = made.create_model()
		var cut: MultiMeshInstance3D = model.get_node_or_null("Letter") as MultiMeshInstance3D
		models.append(cut.multimesh.instance_count if cut != null else -1)
		model.free()
	t.check("its model is its letter cut in the font's pixels: C, Ω, the triangle of its tier, SS",
		models == [_pixels("C"), _pixels("Ω"), LetterModel.SHAPES["▲"].count("#"), _pixels("S") * 2], models)
	t.check("the font draws Ω and Ψ", PixelFont.GLYPHS.has("Ω") and PixelFont.GLYPHS.has("Ψ") and PixelFont.width_of("Ψ") > 3.0, "")
	items.clear()


# --- Melting ---

func _melt(item: ItemInstance) -> bool:
	return smith.handle(player, MerchantCommand.melt(smith, item))


func _test_melt() -> void:
	items.clear()
	var sword: ItemInstance = items.give("short_sword", 2)
	t.check("a piece of gear melts into one letter of its tier", _melt(sword) and _bag() == {"letter D": 1}, _bag())
	items.clear()
	t.check("a boss's relic into an Ω letter for every tier from F: four at C", _melt(items.give("bone_crusher")) and _bag() == {"omega_letter": 4}, _bag())
	items.clear()
	t.check("a relic without a boss too: two at E", _melt(items.give("kicking_crossbow", 1)) and _bag() == {"omega_letter": 2}, _bag())
	items.clear()
	t.check("and the Cursed Finger, a boss's item of a set", _melt(items.give("cursed_finger")) and _bag() == {"omega_letter": 4}, _bag())
	items.clear()
	var legend: ItemData = ItemTests.load_item("short_sword").duplicate() as ItemData
	legend.category = ItemData.Category.LEGENDARY
	var great: ItemInstance = ItemInstance.create(legend, tiers[4])
	player.inventory.pick_up(great)
	t.check("a legendary item into Ψ letters: five at B", _melt(great) and _bag() == {"psi_letter": 5}, _bag())
	items.clear()
	var worn: ItemInstance = items.wear("short_sword")
	var letter: ItemInstance = _letters(0, 3)
	var jelly: ItemInstance = items.give("red_jelly")
	t.check("worn items, letters and jellies do not melt", not _melt(worn) and not _melt(letter) and not _melt(jelly)
		and player.inventory.equipment.slot_of(worn) >= 0 and _bag() == {"letter F": 3, "red_jelly": 1}, _bag())
	items.clear()
	var gobshas: Merchant = (load("res://scenes/npcs/gobshas.tscn") as PackedScene).instantiate() as Merchant
	player.get_parent().add_child(gobshas)
	gobshas.global_position = player.global_position + Vector3(-1.5, 0.0, 0.0)
	var pin: ItemInstance = items.give("leaf_pin")
	t.check("only a merchant who smiths melts", not gobshas.handle(player, MerchantCommand.melt(gobshas, pin)) and _bag() == {"leaf_pin F": 1}, _bag())
	gobshas.free()
	items.clear()


# --- Tempering ---

func _temper(item: ItemInstance) -> bool:
	return smith.handle(player, MerchantCommand.temper(smith, item))


func _test_temper() -> void:
	items.clear()
	var sword: ItemInstance = items.give("short_sword", 2)
	sword.pattern = 7
	sword.version = 1
	_letters(3, 3)
	t.check("raising D to C takes four C letters: three are not enough", not _temper(sword) and _bag() == {"short_sword D": 1, "letter C": 3}, _bag())
	var in_hotbar: ItemInstance = ItemInstance.create(smith.letter, tiers[3])
	player.inventory.pick_up(in_hotbar)
	_letters(2, 2)
	t.check("the fourth may be another stack", _temper(sword) and _bag() == {"short_sword C": 1, "letter D": 2}, _bag())
	var raised: ItemInstance = player.inventory.bag.items().filter(func(item: ItemInstance) -> bool: return item.data.id == &"short_sword")[0]
	t.check("the same item, a tier higher, with its pattern", raised.data == sword.data and raised.pattern == 7 and raised.version == 1 and raised.uid != sword.uid, [raised.pattern, raised.version])
	items.clear()
	var crusher: ItemInstance = items.give("bone_crusher")
	_letters(4, 4)
	_special(smith.omega_letter, 4)
	t.check("a boss's relic from C to B: four B letters and five Ω, four are not enough", not _temper(crusher), _bag())
	_special(smith.omega_letter, 1)
	t.check("five are", _temper(crusher) and _bag() == {"bone_crusher B": 1}, _bag())
	var legend: ItemData = ItemTests.load_item("short_sword").duplicate() as ItemData
	legend.category = ItemData.Category.LEGENDARY
	var price: Array[ItemInstance] = smith.temper_price(ItemInstance.create(legend, tiers[3]))
	t.check("a legendary item from C to B: eight B letters and five Ψ", price.size() == 2 and price[0].count == 8 and price[0].quality == tiers[4]
		and price[1].data == smith.psi_letter and price[1].count == 5, price.map(func(item: ItemInstance) -> String: return "%d %s" % [item.count, item.title()]))
	items.clear()
	var top: ItemInstance = items.give("short_sword", 6)
	_letters(7, 4)
	t.check("gear stops at S; accessories go on", not _temper(top) and Merchant.temper_problem(top) == "Nothing is better"
		and Merchant.temper_problem(ItemInstance.create(ItemTests.load_item("leaf_pin"), tiers[6])).is_empty(), _bag())
	items.clear()
	# A bag with no free cell: the raised item takes the room of the one it was.
	var first: ItemInstance = items.give("short_sword", 0)
	_letters(1, 4)
	while player.inventory.bag.find_space(ItemInstance.create(ItemTests.load_item("leaf_pin"))) != InventoryGrid.NO_CELL:
		items.give("leaf_pin")
	t.check("a full bag is no trouble", _temper(first) and _bag().get("short_sword E", 0) == 1, _bag().get("short_sword E", 0))
	items.clear()
	var data: ItemData = ItemTests.load_item("bone_crusher")
	var kept: ItemInstance = CharacterSave.item_from(CharacterSave.item_dict(ItemInstance.create(data, tiers[5])))
	t.check("a boss's item raised above its tier keeps it in a save, and nothing makes one below it",
		kept.quality == tiers[5] and ItemInstance.create(data, tiers[0]).quality == data.boss_tier, kept.quality.label)
	var table: LootTable = LootTable.new()
	var entry: LootEntry = LootEntry.new()
	entry.item = data
	table.entries = [entry]
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 5
	var ranks: Dictionary[int, int] = {}
	for i: int in 60:
		var rolled: ItemInstance = table.roll_one(random, 4.0, 1 if i % 2 == 0 else -1)
		ranks[rolled.quality.rank] = ranks.get(rolled.quality.rank, 0) + 1
	t.check("it still drops only at its tier, under a cap or with great luck", ranks.keys() == [data.boss_tier.rank], ranks)


# --- Commands ---

func _test_commands() -> void:
	var melt: MerchantCommand = MerchantCommand.from_dict({"type": MerchantCommand.Type.MELT, "uids": [5]})
	t.check("melting and tempering take exactly one item", melt != null and melt.type == MerchantCommand.Type.MELT and melt.uids == [5]
		and MerchantCommand.from_dict({"type": MerchantCommand.Type.TEMPER, "uids": []}) == null
		and MerchantCommand.from_dict({"type": MerchantCommand.Type.MELT, "uids": [1, 2]}) == null
		and MerchantCommand.from_dict({"type": 9, "uids": [1]}) == null, "")


# --- Gobshas's wheel ---

func _test_wheel() -> void:
	var odds: Dictionary[ItemQuality, float] = {tiers[1]: 0.75, tiers[2]: 0.25}
	var slices: Array[ItemQuality] = MerchantPanel.slices_for(odds)
	var spread: bool = true
	for i: int in slices.size():
		if slices[i] == tiers[2] and slices[(i + 1) % slices.size()] == tiers[2]:
			spread = false
	t.check("75% E and 25% D are nine slices and three, spread out", slices.count(tiers[1]) == 9 and slices.count(tiers[2]) == 3 and spread,
		slices.map(func(tier: ItemQuality) -> String: return tier.label))
	var rare: Array[ItemQuality] = MerchantPanel.slices_for({tiers[3]: 0.98, tiers[4]: 0.02} as Dictionary[ItemQuality, float])
	t.check("a tier however unlikely gets a slice", rare.size() == 12 and rare.count(tiers[4]) == 1, rare.size())
	items.clear()
	var gobshas: Merchant = (load("res://scenes/npcs/gobshas.tscn") as PackedScene).instantiate() as Merchant
	player.get_parent().add_child(gobshas)
	gobshas.global_position = player.global_position + Vector3(-1.5, 0.0, 0.0)
	await t.step(2)
	var screen: InventoryScreen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	var panel: MerchantPanel = screen.get_node("Merchant") as MerchantPanel
	screen.open_merchant(gobshas, MerchantPanel.Mode.COMBINE)
	for i: int in 6:
		panel.pick(items.give("leaf_pin"))
	panel.click(panel.trade_up_rect().get_center())
	await t.step(3)
	var bag: Array[ItemInstance] = player.inventory.bag.items()
	t.check("the combined item is in the bag, but the bag does not show it while the wheel spins", bag.size() == 1 and panel.spinning_to == bag[0]
		and panel.is_spinning(), [bag.size(), panel.is_spinning()])
	t.check("nothing goes into the box meanwhile", not panel.pick(items.give("leaf_pin")) and panel.picked.is_empty(), panel.picked.size())
	var stopped: bool = await t.step_until(func() -> bool: return panel._reveal_left > 0.0, 400)
	var under: ItemQuality = panel.wheel_slices()[panel.slice_under_pointer()]
	t.check("it stops on a slice of the tier that came", stopped and under == bag[0].quality, [stopped, under.label, bag[0].quality.label])
	var shown: bool = await t.step_until(func() -> bool: return not panel.is_spinning(), 200)
	t.check("then the item shows in the bag", shown and panel.spinning_to == null, shown)
	screen.set_open(false)
	gobshas.free()
	items.clear()
	await t.step(2)


# --- Going down ---

func _test_down_times() -> void:
	var ally: Player = ThirdSpecialTests.new(t)._add_ally(FIELD + Vector3(1.5, 0.05, 0.0))
	await t.step(2)
	var times: Array[float] = []
	for i: int in 4:
		ally.stats.take_damage(100000.0)
		await t.step(1)
		times.append(ally.down_left)
		ally.stats.revive(1.0)
		ally.down_left = 0.0
		await t.step(1)
	t.check("down for 30 s the first time in a map, 15 the second, 8 from the third on", absf(times[0] - 30.0) < 0.1
		and absf(times[1] - 15.0) < 0.1 and absf(times[2] - 8.0) < 0.1 and absf(times[3] - 8.0) < 0.1, times)
	ally.queue_free()
	await t.step(2)


## Holding E on a downed ally turns the enemies near on the helper.
func _test_revive_draws() -> void:
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	var ally: Player = ThirdSpecialTests.new(t)._add_ally(FIELD + Vector3(1.5, 0.05, 0.0))
	var near: Enemy = _skeleton(FIELD + Vector3(0.0, 0.1, -10.0))
	var far: Enemy = _skeleton(FIELD + Vector3(0.0, 0.1, -25.0))
	await t.step(2)
	ally.stats.take_damage(100000.0)
	await t.step(2)
	t.input.interact = true
	await t.step(20)
	var near_taunt: Statuses = Statuses.find_in(near)
	t.check("the enemies within 15 m are taunted by the helper, those beyond are not", near_taunt.has(&"taunted")
		and near_taunt.taunter() == player and not Statuses.find_in(far).has(&"taunted"), near_taunt.has(&"taunted"))
	await t.step(180)
	t.input.interact = false
	await t.step(2)
	t.check("and the ally still gets up", not ally.is_downed(), ally.down_left)
	await t.step(150)
	t.check("letting go, the taunt runs out in 2 s", not near_taunt.has(&"taunted"), "")
	for node: Node3D in [near, far, ally]:
		node.queue_free()
	await t.step(2)


func _skeleton(at: Vector3) -> Enemy:
	var skeleton: Enemy = SKELETON.instantiate() as Enemy
	skeleton.posted = true
	skeleton.respawns = false
	skeleton.position = at
	player.get_parent().add_child(skeleton)
	skeleton.reset_physics_interpolation()
	return skeleton


# --- Enemies with friends ---

func _test_pace() -> void:
	var scaling: DungeonScaling = load("res://resources/dungeons/graveyard_scaling.tres") as DungeonScaling
	t.check("each further player makes enemies rest 15% less and hit 10% harder", is_equal_approx(scaling.pace_bonus(2), 0.15)
		and is_equal_approx(scaling.pace_bonus(4), 0.45) and is_equal_approx(scaling.damage_bonus(2), 0.1) and scaling.pace_bonus(1) == 0.0,
		[scaling.pace_bonus(2), scaling.damage_bonus(2)])
	player.global_position = FIELD + Vector3(0.0, 0.05, 40.0)
	player.reset_physics_interpolation()
	var alone: Enemy = _skeleton(FIELD + Vector3(-3.0, 0.1, -40.0))
	var party: Enemy = _skeleton(FIELD + Vector3(3.0, 0.1, -40.0))
	await t.step(2)
	party.strengthen(scaling.health_factor(2), scaling.damage_bonus(2), scaling.pace_bonus(2))
	for skeleton: Enemy in [alone, party]:
		skeleton._wait = 2.0
		skeleton._hit_in = 0.35
	await t.step(12)
	t.check("with two players a rest runs out 15% faster", absf((2.0 - party._wait) / (2.0 - alone._wait) - 1.15) < 0.02, [alone._wait, party._wait])
	t.check("its windup does not", is_equal_approx(party._hit_in, alone._hit_in), [alone._hit_in, party._hit_in])
	t.check("and it hits 10% harder", is_equal_approx(Stats.find_in(party).bonus(&"damage_dealt"), 0.1), Stats.find_in(party).bonus(&"damage_dealt"))
	alone.queue_free()
	party.queue_free()
	await t.step(2)


# --- Drops ---

func _test_drop_rates() -> void:
	var amounts: Array[float] = []
	for name: String in ["necromancer_rares", "graveyard_finds", "caster_rares", "skeleton_rares"]:
		amounts.append((load("res://resources/loot/%s.tres" % name) as LootTable).amount)
	t.check("the graveyard's special items drop half as often as before", amounts == [0.25, 0.025, 0.02, 0.015], amounts)

class_name SpecialTests
extends RefCounted
## Special items of all classes, the tome, what is built, and the Marksman.

const SPOT: Vector3 = Vector3(-8.0, 0.05, 40.0)
const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")
## Specials by class.
const OF_CLASS: Dictionary[StringName, Array] = {
	&"wizard": ["wizards_tome", "pact", "scroll_of_fireball", "scroll_of_frost", "scroll_of_sparks", "chalice"],
	&"rogue": ["cloak", "poison_flask", "marked_deck"],
	&"knight": ["horn", "reliquary", "banner"],
	&"brute": ["totem_of_giants", "strawman_trophy", "turret_trophy", "chain"],
	&"marksman": ["quiver", "ammo_pouch", "manual_of_bolts", "manual_of_mending", "grapnel"],
}
const SCROLLS: Array[String] = ["scroll_of_fireball", "scroll_of_frost", "scroll_of_sparks"]

var t: TestRunner
var items: ItemTests
var player: Player
var inventory: Inventory
var tiers: Array[ItemQuality]


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	inventory = t.player.inventory
	tiers = ItemQuality.all()


func run() -> void:
	t.use_config(TestRunner.neutral_config())
	_test_definitions()
	await _test_tome()
	_test_tome_rules()
	await _test_tome_moves_on()
	await _test_tome_drag()
	await _test_spells_of_tome()
	await _test_pact()
	await _test_cloak_and_flask()
	await _test_reliquary()
	await _test_totem()
	await _test_trophies()
	await _test_ammo()
	await _test_sentry()
	await _test_mending()
	await _test_build_limit()
	await _test_marksman()
	await _test_slide_jumps()
	_test_cards()
	items.clear()
	player.queue_class(&"rogue")
	await t.place(SPOT)
	items.clear()


func _test_definitions() -> void:
	for id: StringName in OF_CLASS:
		for name: String in OF_CLASS[id]:
			var data: ItemData = ItemTests.load_item(name)
			t.check("%s is a special of the %s" % [name, id], data is SpecialData and data.classes == [id] and not data.description.is_empty(), data.classes)
			var low: StatBonuses = ItemInstance.create(data).bonuses()
			var high: StatBonuses = ItemInstance.create(data, tiers[13]).bonuses()
			t.check("%s only does its thing at tier F" % name, data.bonuses == null and (low == null or low.describe().is_empty()), data.id)
			t.check("%s gives attributes at higher ones" % name, high.attributes != null and high.attributes.sum() >= 19.0, high.describe())
	var starts: Dictionary[StringName, Array] = {}
	for definition: CharacterClass in ClassRegistry.all():
		starts[definition.id] = []
		for starting: StartingItem in definition.starting_items:
			if starting.item is SpecialData:
				starts[definition.id].append([starting.item.id, starting.in_bag])
	t.check("wizards start with an empty tome and a loose scroll, marksmen with a quiver", starts == {&"wizard": [[&"wizards_tome", false], [&"scroll_of_fireball", true]], &"rogue": [], &"knight": [], &"brute": [], &"marksman": [[&"quiver", false]]}, starts)


# --- Tome ---

func _test_tome() -> void:
	player.queue_class(&"wizard")
	await t.place(SPOT)
	var tome: ItemInstance = inventory.equipment.get_item(Equipment.Slot.SPECIAL)
	var scroll: ItemInstance = inventory.bag.items()[0]
	t.check("a fresh wizard can cast nothing yet", tome.data is TomeData and tome.written.is_empty() and player.casting.spells.is_empty(), player.casting.spells.size())
	player.queue_command(InventoryCommand.inscribe(scroll, tome))
	await t.step(2)
	t.check("a scroll put on it is written in", tome.written == [scroll] and inventory.find(scroll.uid) == null, tome.written.size())
	t.check("and can be cast at once", player.casting.spells.size() == 1 and player.casting.spells[0].display_name == "Fireball", player.casting.spells.size())
	inventory.apply(InventoryCommand.to_bag(tome))
	t.check("not with the tome in the bag", player.casting.spells.is_empty(), "")
	inventory.apply(InventoryCommand.inscribe(items.give("scroll_of_frost", 5), tome))
	t.check("but it can be written into there", tome.written.size() == 2 and player.casting.spells.is_empty(), tome.written.size())
	inventory.apply(InventoryCommand.to_slot(tome))
	t.check("putting it on brings them all", player.casting.spells.size() == 2, player.casting.spells.size())
	t.check("each keeps its tier", tome.written[0].quality == tiers[0] and tome.written[1].quality == tiers[5], "")
	t.check("the tome's bonuses are its own", inventory.total_bonuses().describe().is_empty(), inventory.total_bonuses().describe())
	var copy: InventoryCommand = InventoryCommand.from_dict(InventoryCommand.inscribe(scroll, tome).to_dict())
	t.check("the command can be sent", copy.type == InventoryCommand.Type.INSCRIBE and copy.uid == scroll.uid and copy.target == tome.uid, copy.target)
	t.check("nonsense cannot", InventoryCommand.from_dict({"type": 3, "uid": 1, "target": "x"}) == null and InventoryCommand.from_dict({"type": 9, "uid": 1}) == null, "")
	items.clear()


func _test_tome_rules() -> void:
	items.clear()
	var tome: ItemInstance = items.wear("wizards_tome", InventoryCommand.ANY_SLOT, 6)
	var notices: Array[String] = []
	var listen: Callable = func(text: String) -> void: notices.append(text)
	inventory.message.connect(listen)
	var first: ItemInstance = items.give("scroll_of_fireball", 2)
	t.check("looking writes nothing", inventory.can_apply(InventoryCommand.inscribe(first, tome)) and tome.written.is_empty() and inventory.bag.find(first.uid) == first, tome.written.size())
	inventory.apply(InventoryCommand.inscribe(first, tome))
	var better: ItemInstance = items.give("scroll_of_fireball", 13)
	t.check("no spell twice, not even a better one", not inventory.apply(InventoryCommand.inscribe(better, tome)) and tome.written == [first] and inventory.bag.find(better.uid) == better, notices)
	t.check("only scrolls", not inventory.apply(InventoryCommand.inscribe(items.give("cloak"), tome)) and not inventory.apply(InventoryCommand.inscribe(items.give("leaf_pin"), tome)), notices)
	t.check("only into tomes", not inventory.apply(InventoryCommand.inscribe(better, items.give("pact"))) and not inventory.apply(InventoryCommand.inscribe(better, better)), "")
	var foreign: ItemInstance = ItemInstance.create(ItemTests.load_item("wizards_tome"))
	t.check("not into those of others", not inventory.apply(InventoryCommand.inscribe(better, foreign)) and foreign.written.is_empty(), "")
	t.check("nor scrolls of others", not inventory.apply(InventoryCommand.inscribe(ItemInstance.create(ItemTests.load_item("scroll_of_sparks")), tome)), "")
	t.check("a tome does not go into a tome", not inventory.apply(InventoryCommand.inscribe(items.give("wizards_tome"), tome)), "")
	var odd: ItemData = ItemTests.load_item("scroll_of_sparks").duplicate() as ItemData
	odd.classes = [&"rogue"]
	var rogue_scroll: ItemInstance = ItemInstance.create(odd)
	inventory.pick_up(rogue_scroll)
	t.check("scrolls of other classes neither", not inventory.apply(InventoryCommand.inscribe(rogue_scroll, tome)), notices)
	for id: String in ["scroll_of_frost", "scroll_of_sparks"]:
		inventory.apply(InventoryCommand.inscribe(items.give(id), tome))
	t.check("three pages", tome.written.size() == 3 and player.casting.spells.size() == 3, tome.written.size())
	var fourth: ItemData = ItemTests.load_item("scroll_of_frost").duplicate() as ItemData
	fourth.id = &"other_scroll"
	var full: ItemInstance = ItemInstance.create(fourth)
	inventory.pick_up(full)
	t.check("then it is full", not inventory.apply(InventoryCommand.inscribe(full, tome)) and notices.back() == "No page is left", notices.back())
	t.check("and stays as it is", tome.written[0] == first and tome.written.size() == 3, "")
	inventory.message.disconnect(listen)
	items.clear()


func _test_tome_moves_on() -> void:
	items.clear()
	await t.place(SPOT)
	var tome: ItemInstance = items.give("wizards_tome", 3)
	var scroll: ItemInstance = items.give("scroll_of_sparks", 8)
	inventory.apply(InventoryCommand.inscribe(scroll, tome))
	player.queue_command(InventoryCommand.drop(tome))
	await t.step(3)
	var found: WorldItem = player.interactor.candidate as WorldItem
	t.check("a dropped tome keeps its pages", found != null and found.item == tome and tome.written == [scroll], "")
	t.input.equip = true
	await t.step(3)
	t.input.equip = false
	t.check("and gives them again", player.casting.spells.size() == 1, player.casting.spells.size())
	items.clear()
	var social: SocialTests = SocialTests.new(t)
	social.other = t.map.get_node("TestPlayer") as Player
	social.auto = social.other.get_node("AutoTrader") as AutoTrader
	social.auto.set_physics_process(false)
	var session: TradeSession = await social._begin()
	var traded: ItemInstance = items.give("wizards_tome", 3)
	player.queue_trade(TradeCommand.offer(traded))
	await t.step(70)
	social.other.queue_trade(TradeCommand.accept(session.revision))
	await t.step(3)
	inventory.apply(InventoryCommand.inscribe(items.give("scroll_of_frost"), traded))
	player.queue_trade(TradeCommand.accept(session.revision))
	await t.step(3)
	t.check("writing into an offered tome takes acceptances back", not session.is_over and session.accepted == [false, false], session.accepted)
	await social._accept_both(session)
	t.check("pages are traded with it", session.is_over and social.other.inventory.bag.find(traded.uid) == traded and traded.written.size() == 1, "")
	social.auto.set_physics_process(true)
	social._restock()
	items.clear()
	(player.get_parent().get_node("InventoryScreen") as InventoryScreen).set_open(false)
	await t.step(25)


func _test_tome_drag() -> void:
	items.clear()
	var screen: InventoryScreen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	var panel: InventoryPanel = screen.get_node("Panel") as InventoryPanel
	var tome: ItemInstance = items.wear("wizards_tome")
	var scroll: ItemInstance = items.give("scroll_of_frost")
	var second: ItemInstance = items.give("wizards_tome")
	var other: ItemInstance = items.give("scroll_of_sparks")
	screen.set_open(true)
	await t.step(25)
	var social: SocialTests = SocialTests.new(t)
	social._press(panel, panel._rect_of(scroll).get_center(), true)
	panel._mouse = panel.slot_rect(Equipment.Slot.SPECIAL).get_center()
	t.check("dragged over a worn tome it would be written in", panel._drop_command().type == InventoryCommand.Type.INSCRIBE, panel._drop_command().type)
	social._press(panel, panel.slot_rect(Equipment.Slot.SPECIAL).get_center(), false)
	await t.step(2)
	t.check("letting go does it", tome.written == [scroll], tome.written.size())
	social._press(panel, panel._rect_of(other).get_center(), true)
	social._press(panel, panel._rect_of(second).get_center(), false)
	await t.step(2)
	t.check("also in the bag", second.written == [other] and inventory.bag.find(other.uid) == null, second.written.size())
	var pin: ItemInstance = items.give("leaf_pin")
	social._press(panel, panel._rect_of(pin).get_center(), true)
	social._press(panel, panel._rect_of(second).get_center(), false)
	await t.step(2)
	t.check("other items are just moved", second.written.size() == 1 and inventory.bag.find(pin.uid) == pin, "")
	screen.set_open(false)
	await t.step(25)
	items.clear()


func _test_spells_of_tome() -> void:
	items.clear()
	await t.place(SPOT)
	var tome: ItemInstance = items.wear("wizards_tome")
	for i: int in SCROLLS.size():
		inventory.apply(InventoryCommand.inscribe(items.give(SCROLLS[i], i * 4), tome))
	player.stats.gloop_regen = 0.0
	for i: int in SCROLLS.size():
		player.stats.gloop = 100.0
		var spell: Spell = player.casting.spells[i]
		await _cast(spell.command)
		t.check("%s is cast by its command" % spell.display_name, player.combat.primed == (spell as PrimeAttackSpell).attack and player.stats.gloop == 100.0 - spell.gloop_cost, player.stats.gloop)
		t.check("%s has the tier of its scroll" % spell.display_name, player.combat.primed_source == tome.written[i] and player.combat.primed_source.quality.rank == i * 4, "")
		player.combat.clear_primed()
	var many: ItemData = ItemTests.load_item("wizards_tome").duplicate() as ItemData
	(many as TomeData).moves = player.casting.spells + player.casting.spells
	player.casting.learn(ItemInstance.create(many))
	t.check("never more than five", player.casting.spells.size() == CastController.MAX_SPELLS and CastController.MAX_SPELLS == 5, player.casting.spells.size())
	player.refresh_stats()
	items.clear()
	items.wear("scroll_of_frost", InventoryCommand.ANY_SLOT, 2)
	t.check("a scroll alone still works", player.casting.spells.size() == 1, player.casting.spells.size())
	items.clear()


# --- Wizard, Rogue, Knight, Brute ---

func _test_pact() -> void:
	player.queue_class(&"wizard")
	await t.place(SPOT)
	items.clear()
	items.wear("pact", InventoryCommand.ANY_SLOT, 13)
	player.stats.gloop_regen = 0.0
	player.stats.critical_chance = -1.0
	player.refresh_stats()
	player.stats.critical_chance = -1.0
	player.stats.gloop_regen = 0.0
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -1.4))
	var stats: Stats = Stats.find_in(dummy)
	var taken: Array[Array] = []
	stats.damaged.connect(func(amount: float, type: DamageType.Kind, _critical: bool) -> void: taken.append([roundi(amount), type]))
	stats.max_health = 1000.0
	stats.reset()
	var names: Array[String] = []
	for i: int in 4:
		await _attack(2)
		names.append(player.combat.current.display_name if player.combat.current != null else "")
		await t.step(60)
	t.check("empty hands strike with spectral weapons in turn", names == ["Spectral sword", "Spectral spear", "Spectral hammer", "Spectral sword"], names)
	t.check("for gloop", is_equal_approx(player.stats.gloop, 100.0 - 24.0), player.stats.gloop)
	var bonus: float = 0.7 * player.attributes.total.viscosity
	var wanted: Array[Array] = []
	for base: float in [18.0, 16.0, 26.0, 18.0]:
		wanted.append([roundi((base + bonus) * 4.0), DamageType.Kind.ARCANE])
	t.check("for arcane damage of the pact's tier, with Viscosity", taken == wanted, [taken, wanted])
	var hand: FloatingHand = player.get_node("HandRight") as FloatingHand
	var other_hand: FloatingHand = player.get_node("HandLeft") as FloatingHand
	await _attack(4)
	t.check("the weapon is only there while striking", hand._summoned != null or other_hand._summoned != null, "")
	await t.step(60)
	t.check("then it is gone", hand._summoned == null and other_hand._summoned == null, "")
	player.stats.gloop = 3.0
	var starved: Array[int] = [0]
	var listen: Callable = func() -> void: starved[0] += 1
	player.combat.starved.connect(listen)
	await _attack(2)
	t.check("without gloop it is a punch", player.combat.current == player.combat.unarmed and player.stats.gloop == 3.0 and starved[0] == 1, starved[0])
	await t.step(40)
	player.stats.gloop = 100.0
	await _attack(2)
	t.check("which is not counted", player.combat.current.display_name == "Spectral hammer", player.combat.current.display_name)
	await t.step(60)
	for id: String in ["dagger", "shield"]:
		var held: ItemInstance = items.wear(id)
		await _attack(2)
		t.check("with a %s in hand it does nothing" % id, player.combat.current != null and not player.combat.current.display_name.begins_with("Spectral"), player.combat.current)
		await t.step(50)
		inventory.apply(InventoryCommand.to_bag(held))
	player.combat.starved.disconnect(listen)
	items.clear()
	await _attack(2)
	t.check("nor without the pact", player.combat.current == player.combat.unarmed, "")
	await t.step(30)
	dummy.queue_free()
	player.stats.critical_chance = 0.0
	player.refresh_stats()


func _test_cloak_and_flask() -> void:
	player.queue_class(&"rogue")
	await t.place(SPOT)
	items.clear()
	items.wear("cloak")
	player.stats.gloop_regen = 0.0
	await _cast([InputActions.MOVE_DOWN, InputActions.MOVE_DOWN])
	t.check("the cloak makes invisible", player.statuses.is_invisible() and _paid(20.0), player.stats.gloop)
	player.statuses.clear()
	items.wear("poison_flask", InventoryCommand.ANY_SLOT, 13)
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -6.0))
	player.stats.gloop_regen = 0.0
	player.stats.gloop = 100.0
	await _cast([InputActions.MOVE_LEFT, InputActions.MOVE_DOWN, InputActions.MOVE_RIGHT])
	t.check("the flask waits for the next attack", player.combat.primed != null and player.stats.gloop == 82.0, player.stats.gloop)
	t.input.look = Vector3(0.0, -0.05, -1.0).normalized()
	await _attack(3)
	await t.step(60)
	var zones: Array[Node] = player.get_parent().find_children("*", "GroundZone", false, false)
	t.check("it leaves a puddle", zones.size() == 1, zones.size())
	await t.step(45)
	t.check("that poisons, by the tier of the flask", Statuses.find_in(dummy).has(&"poisoned") and Statuses.find_in(dummy).all()[0].power == 4.0, Stats.find_in(dummy).health)
	for zone: Node in zones:
		zone.queue_free()
	dummy.queue_free()
	player.refresh_stats()
	items.clear()
	await t.step(2)


func _test_reliquary() -> void:
	player.queue_class(&"knight")
	await t.place(SPOT)
	items.clear()
	items.wear("reliquary")
	var near: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -5.0))
	var far: Node3D = _add(DUMMY, Vector3(0.0, 0.0, 9.5))
	var ally: Node3D = _add(DUMMY, Vector3(3.0, 0.0, 0.0))
	Stats.find_in(ally).team = &"players"
	player.stats.gloop_regen = 0.0
	await _cast([InputActions.MOVE_DOWN, InputActions.MOVE_RIGHT, InputActions.MOVE_DOWN])
	t.check("the reliquary weakens enemies within 8 m", Statuses.find_in(near).has(&"sealed") and player.stats.gloop == 75.0, player.stats.gloop)
	t.check("nobody else", Statuses.find_in(far).all().is_empty() and Statuses.find_in(ally).all().is_empty() and player.statuses.all().is_empty(), "")
	t.check("that is combat for both", player.stats.is_in_combat() and Stats.find_in(near).is_in_combat() and not Stats.find_in(far).is_in_combat(), "")
	for dummy: Node3D in [near, far, ally]:
		dummy.queue_free()
	player.refresh_stats()
	items.clear()
	await t.step(1)


func _test_totem() -> void:
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	player.queue_class(&"brute")
	await t.place(SPOT)
	items.clear()
	items.wear("totem_of_giants")
	var before: float = player.stats.total_size()
	var might: float = player.attributes.total.might
	var config: AttributeConfig = player.attributes.config
	await _cast([InputActions.MOVE_UP, InputActions.MOVE_DOWN, InputActions.MOVE_UP])
	t.check("the totem makes huge", is_equal_approx(player.stats.total_size(), before + config.size_of(might + 20.0) - config.size_of(might)), player.stats.total_size())
	await t.step(620)
	t.check("for ten seconds", is_equal_approx(player.stats.total_size(), before), player.stats.total_size())
	items.clear()
	t.use_config(TestRunner.neutral_config())


func _test_trophies() -> void:
	player.queue_class(&"brute")
	await t.place(SPOT)
	items.clear()
	for spec: Array in [["strawman_trophy", Vector3(0.0, 0.0, -2.2), Vector3(0.0, 0.0, -6.5)], ["turret_trophy", Vector3(0.0, 0.0, -8.0), Vector3(0.0, 0.0, -14.0)]]:
		items.wear(spec[0])
		var near: Node3D = _add(DUMMY, spec[1])
		var far: Node3D = _add(DUMMY, spec[2])
		player.stats.reset()
		await _cast([InputActions.MOVE_LEFT, InputActions.MOVE_LEFT, InputActions.MOVE_UP])
		t.check("the %s calls one spirit" % spec[0], player.effects.all().size() == 1 and (player.effects.all()[0] as MinionEffect).positions.size() == 1, player.effects.all().size())
		var shown: EquipmentVisual = player.get_node("EquipmentVisual") as EquipmentVisual
		t.check("it is seen", shown.visual_of(player.effects.all()[0]) is RainClouds, "")
		await t.step(150)
		t.check("it hits what is in its reach", Stats.find_in(near).health <= 92.0 and Stats.find_in(far).health == 100.0 and Stats.find_in(near).get_last_attacker() == player, [Stats.find_in(near).health, Stats.find_in(far).health])
		player.statuses.clear()
		t.check("and goes when its time is over", player.effects.all().is_empty() and shown._effects.is_empty(), "")
		near.queue_free()
		far.queue_free()
		await t.step(2)
	items.clear()


# --- Marksman ---

func _test_ammo() -> void:
	player.queue_class(&"marksman")
	await t.place(SPOT)
	items.clear()
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -5.0))
	var stats: Stats = Stats.find_in(dummy)
	player.stats.critical_chance = -1.0
	for spec: Array in [["quiver", "twig_bow", "flintlock", &"slowed"], ["ammo_pouch", "flintlock", "crossbow", &"vulnerable"]]:
		items.clear()
		player.stats.reset()
		items.wear(spec[0])
		var weapon: ItemInstance = items.wear(spec[1])
		var attack: AttackData = (weapon.data as WeaponData).primary
		stats.reset()
		Statuses.find_in(dummy).clear()
		await _shoot()
		t.check("the %s makes the %s 15%% stronger" % [spec[0], spec[1]], is_equal_approx(100.0 - stats.health, attack.total_damage() * 1.15) and Statuses.find_in(dummy).all().is_empty(), 100.0 - stats.health)
		player.stats.gloop_regen = 0.0
		player.stats.gloop = 100.0
		await _cast([InputActions.MOVE_RIGHT, InputActions.MOVE_RIGHT])
		t.check("its special loads the next shot", player.statuses.all().size() == 1 and _paid(12.0), player.stats.gloop)
		items.wear(spec[2])
		await _shoot()
		t.check("not that of other weapons", Statuses.find_in(dummy).all().is_empty() and player.statuses.all().size() == 1, "")
		items.wear(spec[1])
		await _shoot()
		t.check("which gives its debuff", Statuses.find_in(dummy).has(spec[3]), "")
		t.check("once", player.statuses.all().is_empty(), player.statuses.all().size())
		Statuses.find_in(dummy).clear()
		await _shoot()
		t.check("the one after it is normal", Statuses.find_in(dummy).all().is_empty(), "")
	items.wear("crossbow")
	items.wear("quiver")
	player.combat.current_weapon = inventory.equipment.get_item(Equipment.Slot.WEAPON_RIGHT)
	t.check("crossbows count as bows", is_equal_approx(player.effects.damage_factor((ItemTests.load_item("crossbow") as WeaponData).primary), 1.15), "")
	dummy.queue_free()
	player.stats.critical_chance = 0.0
	player.refresh_stats()
	items.clear()
	await t.step(1)


func _test_sentry() -> void:
	player.queue_class(&"marksman")
	await t.place(SPOT)
	items.clear()
	items.wear("manual_of_bolts", InventoryCommand.ANY_SLOT, 13)
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -8.0))
	# So that it lives through every bolt.
	Stats.find_in(dummy).max_health = 1000.0
	Stats.find_in(dummy).reset()
	player.stats.gloop_regen = 0.0
	await _cast([InputActions.MOVE_DOWN, InputActions.MOVE_UP, InputActions.MOVE_DOWN])
	var own: Array[Build] = Build.all_of(player)
	t.check("a manual builds", own.size() == 1 and player.stats.gloop == 70.0, own.size())
	var sentry: PracticeTurret = own[0].get_parent() as PracticeTurret
	t.check("in front of its owner", sentry.global_position.distance_to(player.global_position) < 2.0 and sentry.global_position.z < player.global_position.z - 1.0 and absf(sentry.global_position.y) < 0.1, sentry.global_position - player.global_position)
	t.check("for its team, and not as a target on the map", Stats.find_in(sentry).team == &"players" and not sentry.is_in_group(MapView.TARGET_GROUP), "")
	await t.step(150)
	var lost: float = 1000.0 - Stats.find_in(dummy).health
	t.check("a sentry shoots at enemies", lost > 0.0 and Stats.find_in(dummy).get_last_attacker() == player, lost)
	var expected: float = (8.0 + player.attributes.total.dexterity * 0.2) * 4.0
	t.check("as strong as its manual", is_equal_approx(own[0].strength_of(8.0), expected) and fmod(lost + 0.01, expected) < 0.1, [lost, expected])
	var health: float = player.stats.health
	Stats.find_in(sentry).take_hit(Hit.make(20.0, DamageType.Kind.PHYSICAL, SPOT, player))
	t.check("allies cannot hurt it, nor it them", Stats.find_in(sentry).health == 60.0 and player.stats.health == health, Stats.find_in(sentry).health)
	Stats.find_in(sentry).take_hit(Hit.make(70.0, DamageType.Kind.PHYSICAL, SPOT, dummy))
	await t.step(2)
	t.check("enemies can destroy it", not is_instance_valid(sentry) and Build.all_of(player).is_empty(), "")
	player.stats.gloop = 100.0
	await _cast([InputActions.MOVE_DOWN, InputActions.MOVE_UP, InputActions.MOVE_DOWN])
	Build.all_of(player)[0].lifetime = 0.1
	await t.step(10)
	t.check("or time does", Build.all_of(player).is_empty(), "")
	dummy.queue_free()
	player.refresh_stats()
	items.clear()
	await t.step(1)


func _test_mending() -> void:
	await t.place(SPOT)
	items.clear()
	items.wear("manual_of_mending")
	player.stats.health_regen = 0.0
	player.stats.take_damage(60.0)
	await _cast([InputActions.MOVE_DOWN, InputActions.MOVE_UP, InputActions.MOVE_DOWN])
	player.stats.health_regen = 0.0
	var before: float = player.stats.health
	await t.step(180)
	t.check("a mending post heals 3 per second", absf(player.stats.health - before - 9.0) < 3.1 and player.stats.health > before + 5.0, player.stats.health - before)
	player.global_position += Vector3(0.0, 0.0, 9.0)
	await t.step(5)
	before = player.stats.health
	await t.step(120)
	t.check("only nearby", player.stats.health == before, player.stats.health - before)
	for own: Build in Build.all_of(player):
		own.tear_down()
	player.refresh_stats()
	player.stats.reset()
	items.clear()
	await t.step(2)


func _test_build_limit() -> void:
	await t.place(SPOT)
	items.clear()
	items.wear("manual_of_mending")
	var first: Build = null
	for i: int in 3:
		player.stats.reset()
		await _cast([InputActions.MOVE_DOWN, InputActions.MOVE_UP, InputActions.MOVE_DOWN])
		if i == 0:
			first = Build.all_of(player)[0]
	await t.step(2)
	t.check("two at a time, the oldest goes", Build.all_of(player).size() == 2 and not is_instance_valid(first), Build.all_of(player).size())
	items.wear("manual_of_bolts")
	player.stats.reset()
	await _cast([InputActions.MOVE_DOWN, InputActions.MOVE_UP, InputActions.MOVE_DOWN])
	await t.step(2)
	t.check("whatever they are", Build.all_of(player).size() == 2, Build.all_of(player).size())
	for own: Build in Build.all_of(player):
		own.tear_down()
	items.clear()
	await t.step(2)


func _test_marksman() -> void:
	player.queue_class(&"rogue")
	await t.place(SPOT)
	var walking: float = player.movement.motor.walk_speed()
	var plain: float = await _slide_length()
	player.queue_class(&"marksman")
	await t.place(SPOT)
	t.check("a marksman walks 12% faster", is_equal_approx(player.movement.motor.walk_speed(), walking * 1.12), player.movement.motor.walk_speed())
	t.check("starts with bow and quiver", inventory.equipment.get_item(Equipment.Slot.WEAPON_RIGHT).data.id == &"twig_bow" and inventory.equipment.get_item(Equipment.Slot.SPECIAL).data.id == &"quiver", "")
	var long: float = await _slide_length()
	t.check("and slides 60% further", absf(long / plain - 1.6) < 0.12, [long, plain])
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	player.progression.queue_level(20)
	await t.step(2)
	var stride: StrideAction = player.action.action as StrideAction
	t.check("more with Elasticity", stride.strength() > 1.5 and player.movement.motor.slide_friction < 0.55, [stride.strength(), player.movement.motor.slide_friction])
	t.use_config(TestRunner.neutral_config())
	player.queue_class(&"rogue")
	await t.place(SPOT)
	t.check("others do not", player.movement.motor.slide_friction == 1.0 and not player.movement.motor.keeps_slide_jumps and is_equal_approx(player.movement.motor.walk_speed(), walking), "")
	items.clear()


func _test_slide_jumps() -> void:
	var ends: Dictionary[StringName, float] = {}
	for id: StringName in ClassRegistry.PATHS:
		player.queue_class(id)
		await t.place(Vector3(-25.0, 0.05, 30.0))
		player.velocity = Vector3(16.0, 0.0, 0.0)
		t.input.crouch = true
		for i: int in 120:
			t.input.jump = not t.motor.on_floor or i % 4 == 3
			await t.step(1)
		ends[id] = t.speed()
		t.input.release_all()
	t.check("chained slide jumps end near walking speed", ends[&"rogue"] < 10.0 and ends[&"knight"] < 10.0 and ends[&"wizard"] < 10.0 and ends[&"brute"] < 10.0, ends)
	t.check("only the marksman keeps his speed", ends[&"marksman"] > 14.5, ends)
	player.queue_class(&"rogue")
	await t.place(SPOT)
	var motor: MovementMotor = t.motor
	for spec: Array in [[0.0, 13.0], [0.25, 13.0], [0.4, 17.0]]:
		await t.place(SPOT)
		player.velocity = Vector3(17.0, 0.0, 0.0)
		motor.time_since_slide = spec[0]
		motor._lose_slide_speed()
		t.check("%s s after a slide a jump leaves %s of 17 m/s" % spec, is_equal_approx(t.speed(), spec[1]), t.speed())
	player.velocity = Vector3(5.0, 0.0, 0.0)
	motor.time_since_slide = 0.0
	motor._lose_slide_speed()
	t.check("slow ones lose nothing", is_equal_approx(t.speed(), 5.0), t.speed())
	await t.place(SPOT)


# --- Cards ---

func _test_cards() -> void:
	var tome: ItemInstance = ItemInstance.create(ItemTests.load_item("wizards_tome"))
	tome.written.append(ItemInstance.create(ItemTests.load_item("scroll_of_frost"), tiers[5]))
	var card: ItemCard = ItemCard.of(tome, player)
	t.check("the card of a tome lists its pages", card.row("Written pages").value == "1 of 3" and card.moves.size() == 1 and card.moves[0].title == "Frostbolt" and card.moves[0].tier == tiers[5] and card.moves[0].gloop == 16.0, card.moves.size())
	var horn: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("horn")), player)
	t.check("that of a taunt how far and how long", horn.row("Taunted for").value == "6 s" and horn.row("Reaches").value == "10 m" and horn.moves[0].gloop == 20.0 and horn.effect_lines.size() == 1, horn.rows.size())
	var chalice: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("chalice"), tiers[13]), player)
	t.check("that of a heal how much", chalice.row("Health per second").value == "24" and chalice.row("Mended for").value == "5 s", chalice.rows.size())
	var deck: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("marked_deck")), player)
	var marked: Array[ItemCard.Row] = deck.rows.filter(func(row: ItemCard.Row) -> bool: return row.label == "Marked for")
	t.check("a status two moves give is listed once", deck.moves.size() == 3 and marked.size() == 1, deck.rows.size())
	var flask: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("poison_flask"), tiers[13]), player)
	t.check("that of a flask its poison", flask.row("Damage per second").value == "20" and flask.moves[0].value.is_empty(), flask.row("Damage per second").value)
	var jelly: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("red_jelly"), tiers[13]), player)
	t.check("that of a jelly what it heals", jelly.row("Health").value == "+%d" % roundi(40.0 * tiers[12].value) and jelly.kind_text == "Consumable", jelly.row("Health").value)


# --- Helpers ---

func _add(scene: PackedScene, offset: Vector3) -> Node3D:
	var made: Node3D = scene.instantiate() as Node3D
	made.position = SPOT + offset
	player.get_parent().add_child(made)
	made.reset_physics_interpolation()
	return made


## Whether a full gloop bar has paid this. A status refreshes the stats, which brings back a little regeneration.
func _paid(cost: float) -> bool:
	return absf(player.stats.gloop - (100.0 - cost)) < 0.5


## Enters a command in casting mode and lets go.
func _cast(command: Array[StringName]) -> void:
	t.input.cast = true
	await t.step(2)
	for key: StringName in command:
		await t.tap(key)
	t.input.cast = false
	await t.step(2)


func _attack(ticks: int) -> void:
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(maxi(ticks - 2, 0))


## Shoots at the dummy straight ahead, 5 m away.
func _shoot() -> void:
	t.input.look = (SPOT + Vector3(0.0, 0.7, -5.0) - player.combat.muzzle_at(player.global_position, t.input.aim)).normalized()
	await _attack(2)
	await t.step(90)


## How far a slide from 14 m/s goes on flat ground.
func _slide_length() -> float:
	await t.place(Vector3(-30.0, 0.05, 30.0))
	player.velocity = Vector3(14.0, 0.0, 0.0)
	t.input.crouch = true
	var from: float = player.global_position.x
	await t.step_until(func() -> bool: return t.state() == MovementState.CROUCH, 400)
	t.input.release_all()
	return player.global_position.x - from

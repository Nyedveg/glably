class_name SpecialTests
extends RefCounted
## Special items of all classes, scrolls in the hotbar, what is built, the Whistle, and the Ranger.

const SPOT: Vector3 = Vector3(-8.0, 0.05, 40.0)
const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")
## Specials by class.
const OF_CLASS: Dictionary[StringName, Array] = {
	&"caster": ["arcane_focus", "pact", "whistle"],
	&"assassin": ["cloak", "poison_flask", "marked_deck"],
	&"tank": ["horn", "reliquary", "chalice", "banner", "totem_of_giants", "chain"],
	&"ranger": ["quiver", "ammo_pouch", "manual_of_bolts", "survival_manual", "grapnel"],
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
	await _test_wizard_start()
	await _test_spells_of_scrolls()
	await _test_pact()
	await _test_cloak_and_flask()
	await _test_reliquary()
	await _test_totem()
	await _test_whistle()
	await _test_ammo()
	await _test_sentry()
	await _test_mending()
	await _test_build_limit()
	await _test_marksman()
	await _test_slide_jumps()
	_test_cards()
	items.clear()
	player.queue_class(&"assassin")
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
	var given: bool = false
	for definition: CharacterClass in ClassRegistry.all():
		starts[definition.id] = definition.starting_specials.map(func(special: SpecialData) -> StringName: return special.id)
		given = given or definition.starting_items.any(func(starting: StartingItem) -> bool: return starting.item is SpecialData)
	t.check("no class is given a special: each chooses one of its own", not given and starts == {&"caster": [&"arcane_focus", &"pact", &"whistle"],
		&"assassin": [&"cloak", &"poison_flask", &"marked_deck"], &"tank": [&"totem_of_giants", &"banner", &"reliquary"],
		&"ranger": [&"quiver", &"grapnel", &"manual_of_bolts", &"survival_manual"]}, starts)


# --- Scrolls ---

func _test_wizard_start() -> void:
	t.check("a class starts only with a special of its own", not player.queue_class(&"caster", &"quiver") and not player.queue_class(&"caster", &"nonsense"), "")
	player.queue_class(&"caster", &"arcane_focus")
	await t.place(SPOT)
	var focus: ItemInstance = inventory.equipment.get_item(Equipment.Slot.SPECIAL)
	var scroll: ItemInstance = inventory.equipment.get_item(Equipment.Slot.CONSUMABLE_1)
	t.check("a fresh caster who chose Arcane Focus wears it, with the Scroll of Fireball in the first hotbar slot", focus.data.id == &"arcane_focus" and scroll.data.id == &"scroll_of_fireball" and inventory.bag.items().is_empty(), "")
	t.check("and can cast it at once", player.casting.spells.size() == 1 and player.casting.spells[0].display_name == "Fireball", player.casting.spells.size())
	await _cast(player.casting.spells[0].command)
	t.check("without using it up", player.combat.primed != null and inventory.equipment.get_item(Equipment.Slot.CONSUMABLE_1) == scroll, "")
	player.combat.clear_primed()
	var old: InventoryCommand = InventoryCommand.from_dict({"type": InventoryCommand.Type.INSCRIBE, "uid": scroll.uid})
	t.check("inscribing is gone: read, but refused, and nothing changes", old != null and not inventory.apply(old) and inventory.equipment.get_item(Equipment.Slot.CONSUMABLE_1) == scroll, "")
	t.check("nonsense commands are still refused", InventoryCommand.from_dict({"type": 9, "uid": 1}) == null, "")
	player.stats.reset()
	items.clear()


func _test_spells_of_scrolls() -> void:
	items.clear()
	await t.place(SPOT)
	items.wear("arcane_focus")
	var scrolls: Array[ItemInstance] = []
	for i: int in SCROLLS.size():
		scrolls.append(items.wear(SCROLLS[i], InventoryCommand.ANY_SLOT, i * 4))
	player.stats.gloop_regen = 0.0
	for i: int in SCROLLS.size():
		player.stats.gloop = 100.0
		var spell: Spell = player.casting.spells[i]
		await _cast(spell.command)
		if not spell is PrimeAttackSpell:
			# The spark zaps at once instead of priming an attack.
			t.check("%s is cast by its command, at once" % spell.display_name, player.combat.primed == null and player.stats.gloop == 100.0 - spell.gloop_cost, player.stats.gloop)
			continue
		t.check("%s is cast by its command" % spell.display_name, player.combat.primed == (spell as PrimeAttackSpell).attack and player.stats.gloop == 100.0 - spell.gloop_cost, player.stats.gloop)
		t.check("%s has the tier of its scroll" % spell.display_name, player.combat.primed_source == scrolls[i] and player.combat.primed_source.quality.rank == i * 4, "")
		player.combat.clear_primed()
	var many: SpecialData = ItemTests.load_item("chalice").duplicate() as SpecialData
	many.moves = []
	for file: String in DirAccess.get_files_at("res://resources/spells/"):
		many.moves.append(load("res://resources/spells/" + file) as Spell)
	var equipment: Equipment = Equipment.new()
	equipment.put(Equipment.Slot.SPECIAL, ItemInstance.create(many))
	player.casting.learn(equipment)
	t.check("never more than twelve", many.moves.size() > 12 and player.casting.spells.size() == CastController.MAX_SPELLS and CastController.MAX_SPELLS == 12, player.casting.spells.size())
	player.casting.learn(inventory.equipment)
	player.refresh_stats()
	items.clear()


# --- Caster, Assassin, Tank ---

func _test_pact() -> void:
	player.queue_class(&"caster")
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
	player.queue_class(&"assassin")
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
	player.queue_class(&"tank")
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
	player.queue_class(&"tank")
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


func _test_whistle() -> void:
	player.queue_class(&"caster")
	await t.place(SPOT)
	items.clear()
	items.wear("whistle")
	for spec: Array in [["pill bug", [InputActions.MOVE_LEFT, InputActions.MOVE_LEFT, InputActions.MOVE_UP], Vector3(0.0, 0.0, -1.6), Vector3(0.0, 0.0, -8.0)], ["lantern moth", [InputActions.MOVE_RIGHT, InputActions.MOVE_RIGHT, InputActions.MOVE_UP], Vector3(0.0, 0.0, -4.0), Vector3(0.0, 0.0, -14.0)]]:
		var near: Node3D = _add(DUMMY, spec[2])
		var far: Node3D = _add(DUMMY, spec[3])
		player.stats.reset()
		var command: Array[StringName] = []
		command.assign(spec[1])
		await _cast(command)
		t.check("the whistle calls a %s for a while" % spec[0], player.effects.all().size() == 1 and player.effects.all()[0] is PetEffect and player.statuses.all().size() == 1 and is_equal_approx(player.statuses.all()[0].status.duration, 20.0), player.effects.all().size())
		var shown: EquipmentVisual = player.get_node("EquipmentVisual") as EquipmentVisual
		t.check("it is seen", shown.visual_of(player.effects.all()[0]) is PetVisual, "")
		await t.step(150)
		t.check("it hits what is in its reach", Stats.find_in(near).health < 100.0 and Stats.find_in(far).health == 100.0 and Stats.find_in(near).get_last_attacker() == player, [Stats.find_in(near).health, Stats.find_in(far).health])
		player.statuses.clear()
		t.check("and goes when its time is over", player.effects.all().is_empty() and shown._effects.is_empty(), "")
		near.queue_free()
		far.queue_free()
		await t.step(2)
	items.clear()


# --- Marksman ---

func _test_ammo() -> void:
	player.queue_class(&"ranger")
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
	player.queue_class(&"ranger")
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
	items.wear("survival_manual")
	var regen: float = player.stats.health_regen_rate()
	var gloop: float = player.stats.gloop_regen_rate()
	await _cast([InputActions.MOVE_DOWN, InputActions.MOVE_UP, InputActions.MOVE_DOWN])
	await t.step(70)
	var fire: Build = Build.all_of(player)[0] if not Build.all_of(player).is_empty() else null
	t.check("the Survival Manual builds a campfire", fire != null and fire.get_parent().scene_file_path.ends_with("campfire.tscn"), "")
	t.check("near it, health and gloop come back 4 a second faster", player.statuses.has(&"warmed") and is_equal_approx(player.stats.health_regen_rate(), regen + 4.0)
		and is_equal_approx(player.stats.gloop_regen_rate(), gloop + 4.0), [regen, player.stats.health_regen_rate()])
	player.global_position += Vector3(0.0, 0.0, 9.0)
	await t.step(200)
	t.check("only nearby", not player.statuses.has(&"warmed") and is_equal_approx(player.stats.health_regen_rate(), regen), player.stats.health_regen_rate())
	for own: Build in Build.all_of(player):
		own.tear_down()
	player.refresh_stats()
	player.stats.reset()
	items.clear()
	await t.step(2)


func _test_build_limit() -> void:
	await t.place(SPOT)
	items.clear()
	items.wear("survival_manual")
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
	player.queue_class(&"assassin")
	await t.place(SPOT)
	var walking: float = player.movement.motor.walk_speed()
	var plain: float = await _slide_length()
	player.queue_class(&"ranger", &"quiver")
	await t.place(SPOT)
	t.check("a marksman walks 12% faster", is_equal_approx(player.movement.motor.walk_speed(), walking * 1.12), player.movement.motor.walk_speed())
	t.check("starts with bow and the quiver it chose", inventory.equipment.get_item(Equipment.Slot.WEAPON_RIGHT).data.id == &"twig_bow" and inventory.equipment.get_item(Equipment.Slot.SPECIAL).data.id == &"quiver", "")
	var long: float = await _slide_length()
	t.check("and slides 60% further", absf(long / plain - 1.6) < 0.12, [long, plain])
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	player.progression.queue_level(20)
	await t.step(2)
	var stride: StrideAction = player.action.action as StrideAction
	t.check("more with Elasticity", stride.strength() > 1.5 and player.movement.motor.slide_friction < 0.55, [stride.strength(), player.movement.motor.slide_friction])
	t.use_config(TestRunner.neutral_config())
	player.queue_class(&"assassin")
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
	t.check("chained slide jumps end near walking speed", ends[&"assassin"] < 10.0 and ends[&"tank"] < 10.0 and ends[&"caster"] < 10.0 and ends[&"tank"] < 10.0, ends)
	t.check("only the marksman keeps his speed", ends[&"ranger"] > 14.5, ends)
	player.queue_class(&"assassin")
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
	var scroll: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("scroll_of_frost"), tiers[5]), player)
	t.check("the card of a scroll shows its spell", scroll.moves.size() == 1 and scroll.moves[0].title == "Frostbolt" and scroll.moves[0].gloop == 16.0 and scroll.kind_text == "Scroll" and scroll.effect_lines.has("Cast from the hotbar, then it is gone"), scroll.moves.size())
	var focus: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("arcane_focus")), player)
	t.check("that of Arcane Focus says scrolls are not used up", focus.item.data.description.contains("without consuming them") and focus.moves.is_empty(), focus.item.data.description)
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

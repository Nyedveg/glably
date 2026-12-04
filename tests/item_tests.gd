class_name ItemTests
extends RefCounted
## Inventory, equipment, pickups and bonuses.

const ITEM_FOLDER: String = "res://resources/items/"
const FAR_AWAY: Vector3 = Vector3(-5.0, 0.05, 36.0)

## Pieces of [method test_set], by id; [method load_item] finds them too.
static var made: Dictionary[String, ItemData] = {}
static var _test_set: ItemSet

var t: TestRunner
var inventory: Inventory


func _init(runner: TestRunner) -> void:
	t = runner
	inventory = t.player.inventory


func run() -> void:
	_test_definitions()
	_test_grid()
	_test_commands()
	_test_swap()
	_test_two_handed()
	_test_two_handed_full_bag()
	_test_class()
	_test_hostile_commands()
	await _test_commands_run_in_tick()
	await _test_pickup()
	await _test_full_bag()
	await _test_wear_from_ground()
	await _test_drop()
	_test_bonuses()
	await _test_bonus_effects()
	await _test_kept_on_death()


## Loads an item definition, or a piece of [method test_set].
static func load_item(id: String) -> ItemData:
	return made[id] if made.has(id) else load(ITEM_FOLDER + id + ".tres") as ItemData


## A set made for the tests alone, as the game has none that can be completed yet: a hood (25 health),
## a coat (10 armor, 40 gloop from S), a glove (2 unarmed damage) and a drop (22 gloop). Two pieces give
## 15 gloop, three 2 gloop a second, all four the buff "Test Buff" (thrown twice as far), a golden body
## and a trail. The registry knows it between [code]use_test_set(true)[/code] and [code](false)[/code].
static func test_set() -> ItemSet:
	if _test_set != null:
		return _test_set
	var pieces: Dictionary[String, Array] = {
		"test_hood": [ItemData.Kind.HAT, Vector2i(2, 2), "mushroom_cap"],
		"test_coat": [ItemData.Kind.ARMOR, Vector2i(2, 2), "bark_vest"],
		"test_glove": [ItemData.Kind.HANDS, Vector2i(1, 1), "oven_mitts"],
		"test_drop": [ItemData.Kind.ACCESSORY, Vector2i(1, 1), "glow_bead"],
	}
	for id: String in pieces:
		var data: ItemData = ItemData.new()
		data.id = StringName(id)
		data.display_name = id.capitalize()
		data.kind = pieces[id][0]
		data.grid_size = pieces[id][1]
		data.category = ItemData.Category.SET
		data.model = load("res://scenes/items/%s.tscn" % pieces[id][2]) as PackedScene
		data.bonuses = StatBonuses.new()
		made[id] = data
	made["test_hood"].bonuses.max_health = 25.0
	made["test_coat"].bonuses.max_armor = 10.0
	made["test_coat"].tertiary = StatBonuses.new()
	made["test_coat"].tertiary.max_gloop = 40.0
	made["test_glove"].bonuses.unarmed_damage = 2.0
	made["test_drop"].bonuses.max_gloop = 22.0
	_test_set = ItemSet.new()
	_test_set.id = &"test"
	_test_set.display_name = "Test"
	_test_set.pieces.assign(pieces.keys().map(func(id: String) -> StringName: return StringName(id)))
	for count: int in [2, 3]:
		var bonus: SetBonus = SetBonus.new()
		bonus.pieces = count
		bonus.bonuses = StatBonuses.new()
		if count == 2:
			bonus.bonuses.max_gloop = 15.0
		else:
			bonus.bonuses.gloop_regen = 2.0
		_test_set.bonuses.append(bonus)
	var buff: LooseEffect = LooseEffect.new()
	buff.display_name = "Test Buff"
	buff.description = "Throws you twice as far."
	_test_set.buff = buff
	_test_set.appearance = SetAppearance.new()
	_test_set.appearance.body_material = load("res://resources/materials/gold.tres") as ShaderMaterial
	var trail: SetTrail = SetTrail.new()
	_test_set.appearance.trail = PackedScene.new()
	_test_set.appearance.trail.pack(trail)
	trail.free()
	return _test_set


## Lets the registry know [method test_set], or forget it.
static func use_test_set(on: bool) -> void:
	var listed: Array[ItemSet] = ItemSetRegistry.all()
	if on and not test_set() in listed:
		listed.append(test_set())
	elif not on:
		listed.erase(test_set())


## Empties the inventory.
func clear() -> void:
	for item: ItemInstance in inventory.equipment.items():
		inventory.apply(InventoryCommand.drop(item))
	for item: ItemInstance in inventory.bag.items():
		inventory.apply(InventoryCommand.drop(item))
	for node: Node in t.get_tree().get_nodes_in_group(WorldItem.GROUP):
		if (node as WorldItem).get_parent().name != "Pickups":
			node.remove_from_group(WorldItem.GROUP)
			node.queue_free()


## Creates an item in the bag, of a tier.
func give(id: String, rank: int = 0) -> ItemInstance:
	var item: ItemInstance = ItemInstance.create(load_item(id), ItemQuality.all()[rank])
	inventory.pick_up(item)
	return item


## Creates an item and equips it.
func wear(id: String, slot: int = InventoryCommand.ANY_SLOT, rank: int = 0) -> ItemInstance:
	var item: ItemInstance = give(id, rank)
	inventory.apply(InventoryCommand.to_slot(item, slot))
	return item


func _test_definitions() -> void:
	var count: int = 0
	for file: String in DirAccess.get_files_at(ITEM_FOLDER):
		if not file.ends_with(".tres"):
			continue
		count += 1
		var data: ItemData = load(ITEM_FOLDER + file) as ItemData
		t.check("%s has a valid size" % data.id, data.has_valid_size(), data.grid_size)
		t.check("%s has a model" % data.id, data.model != null, "")
		if data is SpecialData:
			var moves: int = (data as SpecialData).moves.size()
			t.check("%s has 1 to 3 moves, or does something else" % data.id, moves <= SpecialData.MAX_MOVES and (moves >= 1 or (data as SpecialData).keeps_scrolls or data.effect != null), moves)
		if data is WeaponData:
			var weapon: WeaponData = data as WeaponData
			var is_right: bool = weapon.primary != null and (weapon.style == WeaponData.Style.RANGED or weapon.special != null)
			if weapon.style == WeaponData.Style.SHIELD:
				is_right = weapon.primary == null and weapon.special == null
			t.check("%s has the right attacks" % data.id, is_right, "")
		_check_category(data)
	t.check("136 items exist", count == 136, count)
	var bad: ItemData = ItemData.new()
	bad.kind = ItemData.Kind.HAT
	bad.grid_size = Vector2i(1, 1)
	t.check("a 1x1 hat is invalid", not bad.has_valid_size(), "")


func _check_category(data: ItemData) -> void:
	var item_set: ItemSet = ItemSetRegistry.find_for(data.id)
	t.check("%s is in a set or not" % data.id, (item_set != null) == (data.category == ItemData.Category.SET), "")
	# Pets and body armor have one; specials, relics, legendary items, accessories and hands may.
	var needs: bool = data.kind in [ItemData.Kind.PET, ItemData.Kind.ARMOR]
	var may: bool = needs or data is SpecialData or data.category in [ItemData.Category.RELIC, ItemData.Category.LEGENDARY] or data.kind in [ItemData.Kind.ACCESSORY, ItemData.Kind.HANDS]
	t.check("%s has an effect or not" % data.id, (data.effect != null or not needs) and (data.effect == null or may), "")
	if data.effect != null:
		t.check("%s says what it does" % data.id, not data.effect.description.is_empty() or not data.effect.describe(ItemQuality.lowest(), null)[0].is_empty(), "")
	if data.skin != null:
		t.check("%s has rare versions of its skin" % data.id, data.skin.versions.size() >= 2, "")


func _test_grid() -> void:
	var grid: InventoryGrid = InventoryGrid.new(Vector2i(8, 5))
	var vest: ItemInstance = ItemInstance.create(load_item("bark_vest"))
	var hat: ItemInstance = ItemInstance.create(load_item("mushroom_cap"))
	t.check("place", grid.place(vest, Vector2i(0, 0)), "")
	t.check("not twice", not grid.place(vest, Vector2i(4, 0)), "")
	t.check("no overlap", not grid.place(hat, Vector2i(1, 2)), "")
	t.check("not out of bounds", not grid.place(hat, Vector2i(7, 0)) and not grid.place(hat, Vector2i(0, 4)) and not grid.place(hat, Vector2i(-1, 0)), "")
	t.check("touching is fine", grid.place(hat, Vector2i(2, 0)), "")
	t.check("item_at finds every cell", grid.item_at(Vector2i(1, 2)) == vest and grid.item_at(Vector2i(3, 1)) == hat and grid.item_at(Vector2i(4, 0)) == null, "")
	t.check("remove", grid.remove(vest) and grid.item_at(Vector2i(0, 0)) == null and not grid.remove(vest), "")
	var small: InventoryGrid = InventoryGrid.new(Vector2i(2, 2))
	t.check("auto placing", small.add(hat) and not small.add(ItemInstance.create(load_item("dagger"))), "")


func _test_commands() -> void:
	clear()
	var sword: ItemInstance = give("short_sword")
	t.check("new items go to the bag", inventory.bag.cell_of(sword) == Vector2i(0, 0), inventory.bag.cell_of(sword))
	t.check("move inside the bag", inventory.apply(InventoryCommand.to_bag(sword, Vector2i(5, 2))) and inventory.bag.cell_of(sword) == Vector2i(5, 2), "")
	t.check("move over its own old cells", inventory.apply(InventoryCommand.to_bag(sword, Vector2i(5, 3))), "")
	t.check("equip automatically", inventory.apply(InventoryCommand.to_slot(sword)) and inventory.equipment.slot_of(sword) == Equipment.Slot.WEAPON_RIGHT, "")
	t.check("equipped items leave the bag", inventory.bag.items().is_empty(), "")
	t.check("wrong slot is refused", not inventory.apply(InventoryCommand.to_slot(sword, Equipment.Slot.HAT)) and inventory.equipment.slot_of(sword) == Equipment.Slot.WEAPON_RIGHT, "")
	t.check("unequip", inventory.apply(InventoryCommand.to_bag(sword)) and inventory.bag.find(sword.uid) == sword, "")
	var accessories: Array[ItemInstance] = [wear("leaf_pin"), wear("brass_bell"), wear("glow_bead")]
	var slots: Array[int] = []
	for item: ItemInstance in accessories:
		slots.append(inventory.equipment.slot_of(item))
	t.check("three accessories fill three slots", slots == [Equipment.Slot.ACCESSORY_1, Equipment.Slot.ACCESSORY_2, Equipment.Slot.ACCESSORY_3], slots)
	clear()


func _test_swap() -> void:
	clear()
	var sword: ItemInstance = wear("short_sword")
	var dagger: ItemInstance = wear("dagger")
	t.check("second weapon goes to the left hand", inventory.equipment.slot_of(dagger) == Equipment.Slot.WEAPON_LEFT, "")
	inventory.apply(InventoryCommand.to_slot(dagger, Equipment.Slot.WEAPON_RIGHT))
	t.check("weapons swap hands", inventory.equipment.slot_of(dagger) == Equipment.Slot.WEAPON_RIGHT and inventory.equipment.slot_of(sword) == Equipment.Slot.WEAPON_LEFT, "")
	clear()
	var hat: ItemInstance = give("mushroom_cap")
	var scroll: ItemInstance = give("scroll_of_fireball")
	inventory.apply(InventoryCommand.to_bag(scroll, Vector2i(6, 4)))
	t.check("swap in the bag", inventory.apply(InventoryCommand.to_bag(scroll, Vector2i(1, 1))) and inventory.bag.cell_of(scroll) == Vector2i(1, 1) and inventory.bag.find(hat.uid) != null, "")
	clear()
	var pin: ItemInstance = give("leaf_pin")
	var bell: ItemInstance = give("brass_bell")
	var big: ItemInstance = give("bark_vest")
	inventory.apply(InventoryCommand.to_bag(pin, Vector2i(4, 0)))
	inventory.apply(InventoryCommand.to_bag(bell, Vector2i(5, 0)))
	var before: Vector2i = inventory.bag.cell_of(big)
	t.check("no swap with two items", not inventory.apply(InventoryCommand.to_bag(big, Vector2i(4, 0))) and inventory.bag.cell_of(big) == before and inventory.bag.cell_of(pin) == Vector2i(4, 0), "")
	clear()


func _test_two_handed() -> void:
	clear()
	var sword: ItemInstance = wear("short_sword")
	var dagger: ItemInstance = wear("dagger")
	var crossbow: ItemInstance = wear("crossbow")
	t.check("two-handed goes to the right hand", inventory.equipment.slot_of(crossbow) == Equipment.Slot.WEAPON_RIGHT, "")
	t.check("both weapons move to the bag", inventory.bag.find(sword.uid) != null and inventory.bag.find(dagger.uid) != null, "")
	t.check("the left hand stays empty", inventory.equipment.get_item(Equipment.Slot.WEAPON_LEFT) == null, "")
	inventory.apply(InventoryCommand.to_slot(dagger, Equipment.Slot.WEAPON_LEFT))
	t.check("a one-handed weapon replaces it", inventory.equipment.slot_of(dagger) == Equipment.Slot.WEAPON_LEFT and inventory.bag.find(crossbow.uid) != null and inventory.equipment.get_item(Equipment.Slot.WEAPON_RIGHT) == null, "")
	inventory.apply(InventoryCommand.to_slot(crossbow, Equipment.Slot.WEAPON_LEFT))
	t.check("dropped on the left slot it still goes right", inventory.equipment.slot_of(crossbow) == Equipment.Slot.WEAPON_RIGHT, "")
	clear()


func _test_two_handed_full_bag() -> void:
	clear()
	var sword: ItemInstance = wear("short_sword")
	wear("dagger")
	var crossbow: ItemInstance = give("crossbow")
	while inventory.bag.find_space(ItemInstance.create(load_item("leaf_pin"))) != InventoryGrid.NO_CELL:
		give("leaf_pin")
	# The crossbow frees 2x2 cells: enough for both. Keep one of them busy.
	t.check("fits exactly when the bag is full", inventory.can_apply(InventoryCommand.to_slot(crossbow)), "")
	inventory.apply(InventoryCommand.to_slot(crossbow))
	t.check("swap into a full bag", inventory.equipment.slot_of(crossbow) == Equipment.Slot.WEAPON_RIGHT and inventory.bag.find(sword.uid) != null, "")
	give("leaf_pin")
	t.check("refused without room", not inventory.apply(InventoryCommand.to_bag(crossbow)) and inventory.equipment.slot_of(crossbow) == Equipment.Slot.WEAPON_RIGHT, "")
	clear()


func _test_class() -> void:
	clear()
	inventory.character_class = &"tank"
	var scroll: ItemInstance = give("paintbrush")
	var notices: Array[String] = []
	var listen: Callable = func(text: String) -> void: notices.append(text)
	inventory.message.connect(listen)
	t.check("other classes cannot equip the Paintbrush", not inventory.apply(InventoryCommand.to_slot(scroll)) and inventory.bag.find(scroll.uid) != null, "")
	t.check("and are told why", notices.size() == 1 and notices[0].contains("Caster"), notices)
	inventory.message.disconnect(listen)
	var sword: ItemData = load_item("short_sword").duplicate() as ItemData
	sword.classes = [&"ranger", &"caster"]
	t.check("any item can be for certain classes", not inventory.equipment.accepts(Equipment.Slot.WEAPON_RIGHT, sword, &"tank") and inventory.equipment.accepts(Equipment.Slot.WEAPON_RIGHT, sword, &"ranger") and inventory.equipment.accepts(Equipment.Slot.WEAPON_LEFT, sword, &"caster"), "")
	t.check("and names them", sword.class_names() == "Ranger, Caster" and load_item("dagger").class_names().is_empty(), sword.class_names())
	var limited: Array[StringName] = []
	for file: String in DirAccess.get_files_at(ITEM_FOLDER):
		if file.ends_with(".tres") and not (load(ITEM_FOLDER + file) as ItemData).classes.is_empty():
			limited.append((load(ITEM_FOLDER + file) as ItemData).id)
	var specials: bool = limited.size() == 16
	for id: StringName in limited:
		specials = specials and load_item(id) is SpecialData
	t.check("so far only specials are, and all of them", specials, limited)
	inventory.character_class = &"caster"
	t.check("casters can", inventory.apply(InventoryCommand.to_slot(scroll)) and not t.player.casting.spells.is_empty(), "")
	clear()
	t.check("unequipping removes the moves", t.player.casting.spells.is_empty(), "")


func _test_hostile_commands() -> void:
	clear()
	var sword: ItemInstance = give("short_sword")
	for data: Dictionary in [
		{}, {"type": 9, "uid": 1}, {"type": -1, "uid": 1}, {"type": "x", "uid": 1}, {"type": 1, "uid": "y"},
		{"type": 1, "uid": 1, "slot": 99}, {"type": 0, "uid": 1, "cell": "here"},
	]:
		t.check("command %s is rejected" % [data], InventoryCommand.from_dict(data) == null, "")
	var copy: InventoryCommand = InventoryCommand.from_dict(InventoryCommand.to_bag(sword, Vector2i(3, 1)).to_dict())
	t.check("command survives serialisation", copy != null and copy.uid == sword.uid and copy.cell == Vector2i(3, 1), "")
	var foreign: ItemInstance = ItemInstance.create(load_item("dagger"))
	t.check("items of others cannot be touched", not inventory.apply(InventoryCommand.to_slot(foreign)) and not inventory.apply(InventoryCommand.drop(foreign)), "")
	for cell: Vector2i in [Vector2i(-5, 0), Vector2i(100, 100), Vector2i(7, 4), Vector2i(-2147483648, 2147483647)]:
		t.check("cell %s is rejected" % cell, not inventory.apply(InventoryCommand.to_bag(sword, cell)) and inventory.bag.find(sword.uid) == sword, "")
	t.player.queue_command(null)
	clear()


func _test_commands_run_in_tick() -> void:
	clear()
	await t.place(FAR_AWAY)
	var sword: ItemInstance = give("short_sword")
	t.player.queue_command(InventoryCommand.to_slot(sword))
	t.check("queued commands wait for the tick", inventory.equipment.slot_of(sword) < 0, "")
	await t.step(2)
	t.check("and are applied in it", inventory.equipment.slot_of(sword) == Equipment.Slot.WEAPON_RIGHT, "")
	clear()


func _test_pickup() -> void:
	clear()
	await t.place(FAR_AWAY)
	var world_item: WorldItem = WorldItem.spawn(t.player.get_parent(), ItemInstance.create(load_item("dagger")), FAR_AWAY + Vector3(5.0, 0.0, 0.0))
	await t.step(2)
	t.input.interact = true
	await t.step(2)
	t.check("too far to pick up", inventory.bag.items().is_empty() and t.player.interactor.candidate == null, "")
	t.input.interact = false
	await t.place(FAR_AWAY + Vector3(4.0, 0.0, 0.0))
	t.check("in reach it is offered", t.player.interactor.candidate == world_item, "")
	t.input.interact = true
	await t.step(2)
	t.check("E picks it up", inventory.bag.items().size() == 1 and t.player.interactor.candidate == null, inventory.bag.items().size())
	await t.step(20)
	t.check("only once", inventory.bag.items().size() == 1 and not is_instance_valid(world_item), "")
	t.input.interact = false
	WorldItem.spawn(t.player.get_parent(), ItemInstance.create(load_item("dagger")), t.player.position)
	await t.step(2)
	t.input.cast = true
	t.input.interact = true
	await t.step(3)
	t.check("not while casting", inventory.bag.items().size() == 1, inventory.bag.items().size())
	t.input.release_all()
	await t.step(2)
	clear()
	await t.step(2)


func _test_full_bag() -> void:
	clear()
	await t.place(FAR_AWAY)
	while inventory.bag.find_space(ItemInstance.create(load_item("leaf_pin"))) != InventoryGrid.NO_CELL:
		give("leaf_pin")
	var world_item: WorldItem = WorldItem.spawn(t.player.get_parent(), ItemInstance.create(load_item("dagger")), FAR_AWAY)
	await t.step(2)
	t.input.interact = true
	await t.step(2)
	t.check("a full bag leaves the item on the ground", is_instance_valid(world_item) and not world_item.is_queued_for_deletion() and inventory.bag.items().size() == inventory.bag.size.x * inventory.bag.size.y, inventory.bag.items().size())
	t.input.release_all()
	clear()
	world_item.remove_from_group(WorldItem.GROUP)
	world_item.queue_free()
	await t.step(2)


func _test_wear_from_ground() -> void:
	clear()
	await t.place(FAR_AWAY)
	var old: ItemInstance = wear("mushroom_cap")
	var pan: WorldItem = _on_ground("frying_pan", 4)
	var new_hat: ItemInstance = pan.item
	await t.step(2)
	t.input.equip = true
	await t.step(2)
	t.input.equip = false
	t.check("Q wears what lies there", inventory.equipment.get_item(Equipment.Slot.HAT) == new_hat and not is_instance_valid(pan), "")
	t.check("the old one goes into the bag", inventory.bag.find(old.uid) == old, "")
	await t.step(2)
	while inventory.pick_up(ItemInstance.create(load_item("leaf_pin"))):
		pass
	var worn: ItemInstance = inventory.equipment.get_item(Equipment.Slot.HAT)
	var bucket: ItemInstance = _on_ground("dented_bucket", 0).item
	await t.step(2)
	t.input.equip = true
	await t.step(2)
	t.input.equip = false
	t.check("with a full bag it lands on the ground", inventory.equipment.get_item(Equipment.Slot.HAT) == bucket and inventory.find(worn.uid) == null, "")
	var found: bool = false
	for node: Node in t.get_tree().get_nodes_in_group(WorldItem.GROUP):
		found = found or (node as WorldItem).item == worn
	t.check("and can be taken again", found, "")
	clear()
	inventory.character_class = &"assassin"
	var scroll: WorldItem = _on_ground("chalice", 0)
	await t.step(2)
	t.input.equip = true
	await t.step(2)
	t.input.equip = false
	t.check("not what is for another class", is_instance_valid(scroll) and scroll.is_in_group(WorldItem.GROUP) and inventory.equipment.items().is_empty(), "")
	clear()
	for id: String in ["short_sword", "dagger"]:
		wear(id)
	var staff: ItemInstance = _on_ground("staff", 0).item
	await t.step(2)
	t.input.equip = true
	await t.step(2)
	t.input.equip = false
	t.check("two-handed weapons send both into the bag", inventory.equipment.get_item(Equipment.Slot.WEAPON_RIGHT) == staff and inventory.bag.items().size() == 2 and inventory.equipment.items().size() == 1, inventory.bag.items().size())
	clear()
	await t.step(2)


func _on_ground(id: String, rank: int) -> WorldItem:
	return WorldItem.spawn(t.player.get_parent(), ItemInstance.create(load_item(id), ItemQuality.all()[rank]), FAR_AWAY + Vector3(0.5, 0.0, 0.0))


func _test_drop() -> void:
	clear()
	await t.place(FAR_AWAY)
	var sword: ItemInstance = wear("short_sword")
	t.player.queue_command(InventoryCommand.drop(sword))
	await t.step(3)
	t.check("drop empties the slot", inventory.equipment.slot_of(sword) < 0 and inventory.find(sword.uid) == null, "")
	var on_ground: WorldItem = t.player.interactor.candidate
	t.check("the item lies in front of the player", on_ground != null and on_ground.item == sword and on_ground.global_position.z < t.player.position.z - 0.5, "")
	t.input.interact = true
	await t.step(2)
	t.check("the very same item can be picked up again", inventory.bag.find(sword.uid) == sword, "")
	t.input.release_all()
	clear()
	await t.step(2)


func _test_bonuses() -> void:
	clear()
	var stats: Stats = t.player.stats
	stats.reset()
	wear("mushroom_cap")
	wear("brass_bell")
	t.check("bonuses raise the maximum", stats.total_max_health() == 110.0 and stats.total_max_gloop() == 122.0, [stats.total_max_health(), stats.total_max_gloop()])
	t.check("equipping does not heal", stats.health == 100.0, stats.health)
	stats.reset()
	t.check("reset fills up to it", stats.health == 110.0, stats.health)
	# The cap brings armor of its own, which the reset filled.
	var armor_before: float = stats.armor
	wear("bark_vest")
	t.check("putting armor on does not fill it", stats.total_max_armor() == 22.5 and stats.armor == armor_before and armor_before == 7.5, [stats.armor, stats.total_max_armor()])
	stats.reset()
	stats.take_damage(10.0)
	t.check("armor takes damage first", is_equal_approx(stats.health, 120.0) and is_equal_approx(stats.armor, 12.5), [stats.health, stats.armor])
	clear()
	t.check("bonuses vanish exactly", stats.total_max_health() == 100.0 and stats.total_max_gloop() == 100.0 and stats.health == 100.0 and stats.total_max_armor() == 0.0 and stats.armor == 0.0, stats.health)
	stats.take_damage(10.0)
	t.check("so does the armor", is_equal_approx(stats.health, 90.0), stats.health)
	stats.reset()


func _test_bonus_effects() -> void:
	clear()
	await t.place(FAR_AWAY)
	wear("moss_shawl")
	wear("paper_boat")
	t.input.move = TestRunner.EAST
	await t.step(40)
	t.check("move speed bonus", is_equal_approx(t.speed(), 7.0 * 1.06), t.speed())
	t.input.release_all()
	t.player.stats.spend_gloop(60.0)
	await t.step(60)
	t.check("gloop regen bonus", absf(t.player.stats.gloop - 44.4) < 0.3, t.player.stats.gloop)
	clear()
	await t.step(2)


func _test_kept_on_death() -> void:
	clear()
	await t.place(FAR_AWAY)
	var sword: ItemInstance = wear("short_sword")
	var pin: ItemInstance = give("leaf_pin")
	t.player.stats.take_damage(1000.0)
	await t.step(4)
	t.check("items stay while down", inventory.equipment.slot_of(sword) >= 0 and inventory.bag.find(pin.uid) != null and t.player.is_downed(), "")
	t.player.down_left = 0.05
	await t.step(4)
	t.player.queue_respawn()
	await t.step(3)
	t.check("and are gone with the character", inventory.equipment.slot_of(sword) < 0 and inventory.bag.find(pin.uid) == null and not t.player.stats.is_dead(), "")
	clear()
	await t.step(2)

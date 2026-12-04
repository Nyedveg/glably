class_name Round34Stage4Tests
extends RefCounted
## Round 34, stage 4: the vault. Its chests are the character's own (saved with it, gone with it) or shared by every
## character of the machine (written with each character in one go); items move in and out all or nothing; its panel
## beside the inventory; the open gate; the crystal that opens the game to friends.

const SWORD: String = "res://resources/items/short_sword.tres"
const PAN: String = "res://resources/items/frying_pan.tres"
const HAT: String = "res://resources/items/wizard_hat.tres"
const CROWN: String = "res://resources/items/crown.tres"
const JELLY: String = "res://resources/items/red_jelly.tres"
const LETTER: String = "res://resources/items/letter.tres"
const DUNGEON: String = "res://scenes/maps/estate/dungeon.tscn"
const CRYSTAL_ROOM: String = "res://scenes/maps/estate/rooms/crystal_chamber.tscn"

var t: TestRunner
var player: Player
var inventory: Inventory


func _init(runner: TestRunner) -> void:
	t = runner
	player = t.player
	inventory = player.inventory


func run() -> void:
	_test_commands()
	_test_moves()
	await _test_slots()
	await _test_panel()
	_test_estate()
	_test_crystal()


func _make(path: String) -> ItemInstance:
	return ItemInstance.create(load(path) as ItemData)


func _test_commands() -> void:
	var sword: ItemInstance = _make(SWORD)
	var back: InventoryCommand = InventoryCommand.from_dict(InventoryCommand.to_chest(sword, 5, Vector2i(2, 1)).to_dict())
	t.check("a command into a chest of the vault is read back whole", back != null and back.type == InventoryCommand.Type.MOVE_TO_CHEST
		and back.chest == 5 and back.cell == Vector2i(2, 1) and back.uid == sword.uid, back.to_dict() if back != null else {})
	var wrong: Array[Variant] = [InventoryCommand.MOST_CHESTS, -1, "3", 2.0]
	var read: Array = wrong.map(func(chest: Variant) -> InventoryCommand:
		var data: Dictionary = InventoryCommand.to_chest(sword, 0).to_dict()
		data["chest"] = chest
		return InventoryCommand.from_dict(data))
	t.check("a chest no vault has, or one that is no number, is nonsense", read.all(func(command: Variant) -> bool: return command == null), read)


## Into a chest and out, between chests, swaps, stacks, a full chest, wearing and dropping from one: each move
## happens whole or not at all.
func _test_moves() -> void:
	inventory.clear()
	inventory.shared = inventory.new_chests()
	var sword: ItemInstance = _make(SWORD)
	var pan: ItemInstance = _make(PAN)
	inventory.pick_up(sword)
	inventory.pick_up(pan)
	t.check("a character reaches four chests of its own and four shared ones", inventory.chests().size() == 8
		and inventory.personal.size() == 4 and inventory.chests()[4] == inventory.shared[0], inventory.chests().size())
	var stored: bool = inventory.apply(InventoryCommand.to_chest(sword, 0, Vector2i(3, 2)))
	t.check("an item goes from the bag into a chest, at the cell asked", stored and inventory.personal[0].cell_of(sword) == Vector2i(3, 2)
		and inventory.bag.find(sword.uid) == null and inventory.find(sword.uid) == null, inventory.personal[0].cell_of(sword))
	inventory.apply(InventoryCommand.to_chest(sword, 5))
	t.check("from one chest into another", inventory.shared[1].find(sword.uid) == sword and inventory.personal[0].items().is_empty(), "")
	var pan_cell: Vector2i = inventory.bag.cell_of(pan)
	inventory.apply(InventoryCommand.to_chest(pan, 5, inventory.shared[1].cell_of(sword)))
	t.check("onto another item it swaps: that one goes where this came from", inventory.shared[1].find(pan.uid) == pan
		and inventory.bag.cell_of(sword) == pan_cell, inventory.bag.cell_of(sword))
	inventory.apply(InventoryCommand.to_bag(pan, Vector2i(0, 3)))
	t.check("and out into the bag, at the cell asked", inventory.bag.cell_of(pan) == Vector2i(0, 3) and inventory.shared[1].items().is_empty(), "")

	var c_tier: ItemQuality = ItemQuality.all()[3]
	var held: ItemInstance = ItemInstance.create(load(LETTER) as ItemData, c_tier)
	var kept: ItemInstance = ItemInstance.create(load(LETTER) as ItemData, c_tier)
	held.count = 30
	kept.count = 30
	inventory.pick_up(held)
	inventory.personal[2].add(kept)
	inventory.apply(InventoryCommand.to_chest(held, 2, inventory.personal[2].cell_of(kept)))
	t.check("letters go onto equal ones in a chest, the rest stays in the bag", kept.count == 50 and held.count == 10
		and inventory.bag.find(held.uid) == held, [kept.count, held.count])
	var more: ItemInstance = ItemInstance.create(load(LETTER) as ItemData, c_tier)
	more.count = 5
	inventory.pick_up(more)
	inventory.apply(InventoryCommand.to_chest(held, 2))
	inventory.apply(InventoryCommand.to_chest(more, 2))
	t.check("a right click tops up an equal stack there that has room, else takes a cell of its own", kept.count == 50
		and held.count == 15 and inventory.personal[2].find(held.uid) == held and inventory.find(more.uid) == null
		and inventory.personal[2].items().size() == 2, [kept.count, held.count, more.count])

	for i: int in 45:
		inventory.personal[1].add(_make(JELLY))
	var messages: Array[String] = []
	var listen: Callable = func(text: String) -> void: messages.append(text)
	inventory.message.connect(listen)
	var sword_cell: Vector2i = inventory.bag.cell_of(sword)
	var refused: bool = inventory.apply(InventoryCommand.to_chest(sword, 1))
	var nowhere: bool = inventory.apply(InventoryCommand.to_chest(sword, 8))
	inventory.message.disconnect(listen)
	t.check("a full chest, or one that is not there, takes nothing and changes nothing", not refused and not nowhere
		and inventory.bag.cell_of(sword) == sword_cell and inventory.personal[1].items().size() == 45 and messages == ["Chest is full"], messages)

	var hat: ItemInstance = _make(HAT)
	var crown: ItemInstance = _make(CROWN)
	inventory.wear_new(crown, Equipment.Slot.HAT)
	inventory.personal[3].place(hat, Vector2i(6, 3))
	var worn: bool = inventory.apply(InventoryCommand.to_slot(hat))
	t.check("worn straight from a chest, what it replaces goes where it lay", worn and inventory.equipment.get_item(Equipment.Slot.HAT) == hat
		and inventory.personal[3].cell_of(crown) == Vector2i(6, 3), inventory.personal[3].cell_of(crown))
	var dropped: Array[ItemInstance] = []
	var on_drop: Callable = func(item: ItemInstance) -> void: dropped.append(item)
	inventory.dropped.connect(on_drop)
	inventory.apply(InventoryCommand.drop(crown))
	inventory.dropped.disconnect(on_drop)
	t.check("and dropped from a chest onto the ground", dropped == [crown] and inventory.personal[3].items().is_empty(), dropped)

	inventory.apply(InventoryCommand.to_chest(sword, 0))
	inventory.apply(InventoryCommand.to_chest(pan, 0))
	inventory.apply(InventoryCommand.to_chest(held, 2))
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	t.check("a thief finds nothing in the vault, nor can it pay or be used", inventory.steal(random) == null
		and inventory.find(sword.uid) == null and inventory.bag.items().is_empty(), inventory.bag.items().size())
	inventory.clear()
	inventory.shared = []


## Saved characters: each finds its own chests and the shared ones, which are written with it in one go, and its own
## are gone with it.
func _test_slots() -> void:
	var path: String = TestRunner.SAVE_FILE
	var slots: CharacterSlots = player.get_parent().get_node("CharacterSlots") as CharacterSlots
	var class_id: StringName = player.character_class.id
	TestRunner.clear_saves()
	inventory.clear()
	var sword: ItemInstance = _make(SWORD)
	inventory.personal[0].add(sword)
	inventory.pick_up(_make(HAT))
	var first: Dictionary = CharacterSave.dict_of(player)
	t.check("a character is written with its own four chests, and friends are never told of them",
		(first["vault"] as Array).size() == 4 and ((first["vault"] as Array)[0] as Array).size() == 1
		and not CharacterSave.look_of(player).has("vault"), first["vault"])
	var second: Dictionary = first.duplicate(true)
	second["vault"] = []
	second["bag"] = []
	var shared: InventoryGrid = InventoryGrid.new(inventory.chest_size)
	shared.add(_make(PAN))
	SaveSlots.write(path, 0, first, [CharacterSave.grid_list(shared), [], [], []])
	SaveSlots.write(path, 1, second)
	inventory.clear()
	slots.active = -1
	slots.open()
	slots.choose(0)
	await t.step(2)
	var hat: ItemInstance = inventory.bag.items()[0] if not inventory.bag.items().is_empty() else null
	t.check("played, it finds its own chest as it left it and the shared ones as the file keeps them",
		_ids(inventory.personal[0]) == ["short_sword"] and _ids(inventory.shared[0]) == ["frying_pan"] and hat != null, [_ids(inventory.personal[0]), _ids(inventory.shared[0])])
	player.queue_command(InventoryCommand.to_chest(hat, 5))
	await t.step(2)
	slots.open()
	var file_bag: Array = (SaveSlots.read(path)[0] as Dictionary)["bag"]
	var file_shared: Array = SaveSlots.shared_vault(path)
	t.check("what went into a shared chest is written in the same go as the bag it left", file_bag.is_empty()
		and (file_shared[1] as Array).size() == 1, [file_bag.size(), file_shared])
	slots.choose(1)
	await t.step(2)
	t.check("another character finds its own chests empty and the shared ones as the first left them",
		inventory.personal.all(func(chest: InventoryGrid) -> bool: return chest.items().is_empty())
		and _ids(inventory.shared[0]) == ["frying_pan"] and _ids(inventory.shared[1]) == ["wizard_hat"], _ids(inventory.shared[1]))
	slots.open()
	slots.choose(0)
	await t.step(2)
	t.check("and the first its own again", _ids(inventory.personal[0]) == ["short_sword"], _ids(inventory.personal[0]))
	player.queue_perish()
	await t.step(3)
	var graves: Array = SaveSlots.graveyard(path)
	t.check("gone for good, its own chests go with it; the shared ones stay", SaveSlots.read(path)[0] == null
		and not (graves[0] as Dictionary).has("vault") and (SaveSlots.shared_vault(path)[1] as Array).size() == 1, graves.size())
	var over: GameOverScreen = player.get_parent().get_node("GameOver") as GameOverScreen
	over.visible = false
	over.hud.visible = true
	player.queue_respawn()
	player.queue_class(class_id)
	await t.step(2)
	slots.visible = false
	slots.active = -1
	slots._shared_read = false
	inventory.clear()
	inventory.shared = []
	ClassSelect.set_controls(player, null, true)
	TestRunner.clear_saves()


func _ids(chest: InventoryGrid) -> Array[String]:
	var ids: Array[String] = []
	for item: ItemInstance in chest.items():
		ids.append(String(item.data.id))
	return ids


## A chest of the vault opens the inventory with it beside it; drags, right clicks and tabs move items and switch
## chests; walking away closes it.
func _test_panel() -> void:
	var shell: GameShell = player.get_parent() as GameShell
	var screen: InventoryScreen = shell.get_node("InventoryScreen") as InventoryScreen
	var vault: VaultPanel = screen.get_node("Vault") as VaultPanel
	var panel: InventoryPanel = screen.get_node("Panel") as InventoryPanel
	inventory.clear()
	inventory.shared = inventory.new_chests()
	var sword: ItemInstance = _make(SWORD)
	inventory.pick_up(sword)
	var chest: VaultChest = VaultChest.new()
	chest.chest = 1
	shell.add_child(chest)
	chest.global_position = player.global_position + Vector3(1.0, 0.0, 0.0)
	shell._on_interacted(chest)
	t.check("using a chest of the vault opens the inventory with that chest beside it", screen.is_open and vault.is_shown()
		and vault.chest == 1 and panel.free_width() <= vault.rect().position.x, vault.chest)
	panel._dragged = sword
	panel._grab_cell = Vector2i.ZERO
	panel._mouse = vault.cells_rect().position + Vector2(2.5, 1.5) * InventoryPanel.CELL
	var command: InventoryCommand = panel._drop_command()
	panel._dragged = null
	t.check("letting go over its cells puts the item into that chest at that cell", command != null
		and command.type == InventoryCommand.Type.MOVE_TO_CHEST and command.chest == 1 and command.cell == Vector2i(2, 1), command.to_dict() if command != null else {})
	t.check("its tabs switch to another chest, the shared ones too", vault.click(vault.tab_rect(6).get_center()) and vault.chest == 6
		and vault.is_shared(6) and not vault.is_shared(3), vault.chest)
	panel._mouse = panel.origin() + InventoryPanel.BAG_POSITION + Vector2(inventory.bag.cell_of(sword)) * InventoryPanel.CELL + Vector2.ONE * 5.0
	panel._quick_move()
	await t.step(2)
	t.check("a right click on a bag item stores it in the chest shown", inventory.shared[2].find(sword.uid) == sword, "")
	panel._mouse = vault.rect_of(sword).get_center()
	t.check("its card is the hovered item's", panel.hovered_item() == sword and panel.hovered_rect() == vault.rect_of(sword), "")
	panel._quick_move()
	await t.step(2)
	t.check("and one on a stored item takes it out into the bag", inventory.bag.find(sword.uid) == sword, "")
	chest.global_position += Vector3(10.0, 0.0, 0.0)
	await t.step(2)
	t.check("walking away puts the chest away", not vault.is_shown() and screen.is_open, "")
	screen.set_open(false)
	chest.free()
	inventory.clear()
	inventory.shared = []
	await t.step(12)


func _test_estate() -> void:
	var dungeon: Node = (load(DUNGEON) as PackedScene).instantiate()
	var chests: Array[VaultChest] = []
	for node: Node in dungeon.get_node("Chests").get_children():
		if node is VaultChest:
			chests.append(node as VaultChest)
	var indexes: Array[int] = []
	var named: bool = true
	for chest: VaultChest in chests:
		indexes.append(chest.chest)
		var shared: bool = chest.chest >= 4
		named = named and chest.scene_file_path.ends_with("vault_chest_shared.tscn" if shared else "vault_chest.tscn") \
			and chest.prompt == ("Open shared chest %d" % (chest.chest - 3) if shared else "Open your chest %d" % (chest.chest + 1))
	indexes.sort()
	t.check("the vault holds four chests of the character's own and four shared ones in gold, each with its name", indexes == [0, 1, 2, 3, 4, 5, 6, 7] and named, indexes)
	var clear: bool = true
	for bar: Node in dungeon.get_node("VaultGate").get_children():
		var box: BlockoutBox = bar as BlockoutBox
		clear = clear and box.position.z + box.size.z * 0.5 <= 3.31 and box.position.x - box.size.x * 0.5 >= -1.71
	t.check("its gate stands open beside the doorway, out of the way", clear and dungeon.get_node("VaultGate").get_child_count() >= 8, "")
	dungeon.free()


func _test_crystal() -> void:
	var shell: GameShell = player.get_parent() as GameShell
	var room: Node3D = (load(CRYSTAL_ROOM) as PackedScene).instantiate() as Node3D
	shell.add_child(room)
	var crystal: CrystalSwitch = room.get_node("Switch") as CrystalSwitch
	crystal._process(0.0)
	t.check("alone, the Spire's crystal opens the game to friends", crystal.prompt == "Open to friends"
		and is_equal_approx(crystal.beacon.light_energy, crystal.closed_energy), crystal.prompt)
	var session: NetSession = NetSession.new()
	session.is_hosting = true
	NetSession.current = session
	crystal._process(0.0)
	t.check("while it is open, it closes it, and shines brighter", crystal.prompt == "Close to friends"
		and is_equal_approx(crystal.beacon.light_energy, crystal.open_energy), crystal.prompt)
	session.is_hosting = false
	session.invitation = {"map": "res://scenes/maps/test_map.tscn"}
	var told: Array[String] = []
	var listen: Callable = func(text: String) -> void: told.append(text)
	inventory.message.connect(listen)
	shell._on_interacted(crystal)
	crystal._process(0.0)
	inventory.message.disconnect(listen)
	t.check("a guest's crystal is the host's: it only says so", crystal.prompt == "Look at the crystal"
		and told == ["Only the host can close the game"] and NetSession.current == session, told)
	NetSession.current = null
	session.free()
	room.free()

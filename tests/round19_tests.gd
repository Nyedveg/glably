class_name Round19Tests
extends RefCounted
## Round 19: the swing streak at the blade, pets that find the ground and float in the air, pet cards
## in parts, the level on the line's bottom, gold attributes, particles of class actions, pot pieces at
## the pot, using from the bag, one dash in the air, Gobshas's trades, and Glably's Estate with its
## pedestals and doors. The estate is played last, with the test map out of the tree.

const SPOT: Vector3 = Vector3(-30.0, 0.05, 46.0)
## A block to stand on the edge of, far from everything else.
const LEDGE: Vector3 = Vector3(-20.0, 0.0, 40.0)
const MERCHANT_SPOT: Vector3 = Vector3(-26.0, 0.0, 33.0)
const ESTATE: String = "res://scenes/maps/estate.tscn"

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	await _test_swing_trail()
	await _test_pets()
	_test_pet_card()
	_test_interface()
	await _test_action_trails()
	await _test_air_dash()
	await _test_pot_pieces()
	_test_use_command()
	await _test_merchant()
	await _test_estate()
	items.clear()
	player.queue_class(&"assassin")
	await t.step(2)


# --- Fixes ---

func _test_swing_trail() -> void:
	items.clear()
	player.queue_class(&"tank")
	await t.place(SPOT)
	var trail: SwingTrail = player.get_node("SwingTrail") as SwingTrail
	var farthest: float = -1.0
	t.input.attack = true
	for i: int in 30:
		await t.step(1)
		if trail.is_shown():
			farthest = maxf(farthest, trail.streak.newest().distance_to(player.global_position))
	t.input.attack = false
	t.check("the streak is drawn at the blade, wherever the player went", farthest >= 0.0 and farthest < 2.5 and trail.streak.global_transform == Transform3D.IDENTITY, farthest)
	await t.step(30)


func _test_pets() -> void:
	items.clear()
	player.queue_class(&"assassin")
	var block: BlockoutBox = BlockoutBox.new()
	block.size = Vector3(3.0, 2.0, 3.0)
	player.get_parent().add_child(block)
	block.global_position = LEDGE
	await t.place(TestRunner.OPEN_GROUND)
	items.wear("pill_bug")
	await t.step(60)
	var pet: PetEffect = _pet()
	t.check("on flat ground a pet stands beside its wearer", pet.positions[0].distance_to(player.global_position) < 1.6 and absf(pet.positions[0].y - player.global_position.y) < 0.15, pet.positions[0] - player.global_position)
	# Right of the wearer is over the edge, so the left side is taken.
	await t.place(LEDGE + Vector3(1.0, 2.05, 0.0))
	player.movement.motor.facing = Vector2(0.0, -1.0)
	await t.step(60)
	t.check("at an edge it stands on the ground beside, not over the drop", absf(pet.positions[0].y - (LEDGE.y + 2.0)) < 0.15 and pet.positions[0].x < player.global_position.x, pet.positions[0])
	await t.launch(Vector3(0.0, 7.0, 0.0))
	await t.step(20)
	var height: float = pet.positions[0].y - player.global_position.y
	t.check("while its wearer is in the air a walking pet stays on the ground", absf(pet.positions[0].y) < 0.3 and height < -2.0, [pet.positions[0].y, height])
	await t.place(TestRunner.OPEN_GROUND)
	await t.step(30)
	var place: Vector3 = pet._place_of(0)
	pet.positions[0] = place + Vector3(1.5, 0.0, 0.0)
	pet.velocity = Vector3.ZERO
	var furthest_past: float = 0.0
	for i: int in 90:
		await t.step(1)
		furthest_past = minf(furthest_past, pet.positions[0].x - place.x)
	t.check("it swings past its place by a hair, then settles", furthest_past < -0.005 and furthest_past > -0.05 and absf(pet.positions[0].x - place.x) < 0.05, [furthest_past, pet.positions[0].x - place.x])
	block.queue_free()
	items.clear()
	await t.step(2)


func _test_pet_card() -> void:
	var bug: ItemInstance = ItemInstance.create(ItemTests.load_item("pill_bug"), ItemQuality.all()[6])
	var card: ItemCard = ItemCard.of(bug, player)
	t.check("a pet card has a part for each attack", card.sections.size() == 2 and card.sections[0].title.begins_with("Normal") and card.sections[1].title.begins_with("Special"), card.sections.map(func(part: ItemCard.Section) -> String: return part.title))
	var rate: ItemCard.Row = _row_of(card.sections[0], "Rate")
	t.check("how often it attacks, with the wearer's attack speed", rate != null and rate.note.contains(" x ") and rate.note.ends_with("%"), rate.note if rate != null else "")
	t.check("what it grows with", _row_of(card.sections[0], "Per Might") != null and _row_of(card.sections[0], "Per Dexterity") != null and _row_of(card.sections[1], "Per Might") != null, "")
	var chance: ItemCard.Row = _row_of(card.sections[1], "Chance")
	t.check("and how likely its special is, from Viscosity", chance != null and chance.note.ends_with("Viscosity"), chance.note if chance != null else "")


func _test_interface() -> void:
	var bar: LevelBar = player.get_parent().find_children("*", "LevelBar", true, false)[0] as LevelBar
	t.check("the level stands on the bottom edge of its line", is_equal_approx(bar.level_baseline(), floorf(bar.level_middle().y + (LevelBar.WIDTH + 2.0) * 0.5)) and bar.level_baseline() > bar.level_middle().y, [bar.level_baseline(), bar.level_middle()])
	player.attributes.fill_oozes()
	var all_gold: bool = true
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		all_gold = all_gold and AttributeGrid.color_of(player, kind) == AttributeGrid.FULL
	player.attributes.clear_oozes()
	t.check("an attribute is gold once all its oozes are eaten", all_gold and AttributeGrid.color_of(player, AttributeValues.Kind.MIGHT) != AttributeGrid.FULL, "")
	var overlay: DebugOverlay = player.get_parent().find_children("*", "DebugOverlay", true, false)[0] as DebugOverlay
	t.check("the overlay lists F8", overlay._describe().contains("F8"), "")
	var jelly: ItemInstance = ItemInstance.create(ItemTests.load_item("red_jelly"))
	var reminder: bool = ItemCard.of(jelly, player).moves.any(func(move: ItemCard.Move) -> bool: return move.buttons == [InputActions.CAST, InputActions.ATTACK])
	t.check("consumable cards say Shift and a click use them from the bag", reminder and CommandArrows.is_key(InputActions.CAST), "")
	t.check("the font writes Gobšas", PixelFont.GLYPHS.has("š"), "")


func _test_action_trails() -> void:
	var trail: ActionTrail = player.get_node("ActionTrail") as ActionTrail
	player.queue_class(&"assassin")
	await t.place(TestRunner.OPEN_GROUND)
	await t.double_tap(InputActions.MOVE_LEFT)
	t.check("a dash leaves a sheet of air", await _shows(trail, 10), player.movement.current)
	await t.step(40)
	player.queue_class(&"caster")
	await t.place(TestRunner.OPEN_GROUND)
	t.input.jump = true
	await t.step(2)
	t.input.jump = false
	await t.step(12)
	t.input.jump = true
	await t.step(2)
	t.input.jump = false
	t.check("a double jump a ring and a streak", await _shows(trail, 10) and trail.ring.emitting, "")
	await t.step_until(func() -> bool: return t.motor.on_floor, 120)
	player.queue_class(&"tank")
	await t.place(TestRunner.OPEN_GROUND)
	t.input.crouch = true
	await t.step(70)
	t.input.jump = true
	await t.step(2)
	t.input.jump = false
	t.input.crouch = false
	t.check("a charged jump too", await _shows(trail, 10), "")
	await t.step_until(func() -> bool: return t.motor.on_floor, 180)


func _test_air_dash() -> void:
	player.queue_class(&"assassin")
	await t.place(TestRunner.OPEN_GROUND + Vector3.UP * 12.0, false)
	await t.double_tap(InputActions.MOVE_LEFT)
	await t.step(1)
	t.check("a rogue dashes in the air", player.movement.current == MovementState.DASH, player.movement.current)
	await t.step(15)
	var gloop: float = player.stats.gloop
	await t.double_tap(InputActions.MOVE_RIGHT)
	await t.step(1)
	t.check("but only once", player.movement.current != MovementState.DASH and not t.motor.on_floor and player.stats.gloop >= gloop - 1.0, [player.movement.current, gloop - player.stats.gloop])
	await t.step_until(func() -> bool: return t.motor.on_floor, 180)
	await t.step(5)
	await t.double_tap(InputActions.MOVE_LEFT)
	await t.step(1)
	t.check("the ground gives it back", player.movement.current == MovementState.DASH, player.movement.current)
	await t.step(30)


func _test_pot_pieces() -> void:
	var pot: Breakable = t.map.get_node("Breakables/Pot4") as Breakable
	Stats.find_in(pot).take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, pot.global_position, player))
	await t.step(1)
	var pieces: Array[Node] = pot.find_children("*", "CPUParticles3D", false, false)
	var piece: CPUParticles3D = pieces[0] as CPUParticles3D if not pieces.is_empty() else null
	t.check("a pot bursts where it stands", piece != null and piece.local_coords and piece.global_position.distance_to(pot.global_position + Vector3.UP * 0.35) < 0.05, piece.global_position if piece != null else Vector3.ZERO)
	Stats.find_in(pot).reset()


func _test_use_command() -> void:
	items.clear()
	var jelly: ItemInstance = items.give("red_jelly")
	jelly.count = 2
	t.check("the inventory cannot use anything by itself", not player.inventory.apply(InventoryCommand.use(jelly)) and player.inventory.bag.find(jelly.uid) == jelly and jelly.count == 2, jelly.count)
	var sent: InventoryCommand = InventoryCommand.from_dict(InventoryCommand.use(jelly).to_dict())
	t.check("using can be sent", sent != null and sent.type == InventoryCommand.Type.USE and sent.uid == jelly.uid, "")
	items.clear()


# --- Gobshas ---

func _six() -> Array[ItemInstance]:
	var given: Array[ItemInstance] = []
	for id: String in ["leaf_pin", "brass_bell", "glow_bead", "eel_scale", "rubber_band", "pebble"]:
		given.append(items.give(id if ResourceLoader.exists(ItemTests.ITEM_FOLDER + id + ".tres") else "leaf_pin"))
	return given


func _test_merchant() -> void:
	items.clear()
	var gobshas: Merchant = (load("res://scenes/npcs/gobshas.tscn") as PackedScene).instantiate() as Merchant
	player.get_parent().add_child(gobshas)
	gobshas.global_position = MERCHANT_SPOT
	await t.place(MERCHANT_SPOT + Vector3(2.0, 0.05, 0.0))
	await t.step(3)
	t.check("a merchant can be talked to", player.interactor.candidate == gobshas, player.interactor.candidate)
	var screen: InventoryScreen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	var shown: MerchantPanel = screen.get_node("Merchant") as MerchantPanel
	var talk: MerchantDialogue = player.get_parent().get_node("MerchantDialogue") as MerchantDialogue
	t.input.interact = true
	await t.step(2)
	t.input.interact = false
	await t.step(2)
	t.check("which starts a talk with his portrait and his only trade, combining", talk.visible and talk.merchant == gobshas and talk.modes() == [MerchantPanel.Mode.COMBINE] and not screen.is_open, [talk.visible, talk.modes()])
	# Bartering is for another NPC to come; its code stays, tried here with one of the old offers.
	gobshas.offers.append(load("res://resources/offers/red_jellies_for_leaf_pin.tres") as MerchantOffer)
	t.check("one with offers barters too", talk.modes() == [MerchantPanel.Mode.BARTER, MerchantPanel.Mode.COMBINE], talk.modes())
	talk.choose(0)
	await t.step(2)
	t.check("bartering opens the swaps beside the inventory, without the box", not talk.visible and screen.is_open and shown.merchant == gobshas and shown.mode == MerchantPanel.Mode.BARTER and shown.item_at(shown.want_rect(0, 0).get_center()) != null and not shown.pick(items.give("leaf_pin")), screen.is_open)
	items.clear()
	screen.set_open(false)
	await t.step(2)
	screen.open_merchant(gobshas, MerchantPanel.Mode.COMBINE)
	await t.step(2)
	t.check("combining opens only the box", shown.mode == MerchantPanel.Mode.COMBINE and shown.item_at(shown.want_rect(0, 0).get_center()) == null and shown.pick(items.give("leaf_pin")), shown.mode)
	items.clear()
	var jellies: ItemInstance = items.give("red_jelly")
	jellies.count = 2
	t.check("he wants all of an offer", not gobshas.can_offer(player, 0), "")
	player.queue_merchant(MerchantCommand.take_offer(gobshas, 0))
	await t.step(2)
	t.check("or nothing changes hands", jellies.count == 2 and player.inventory.bag.items().size() == 1, player.inventory.bag.items().size())
	jellies.count = 4
	player.queue_merchant(MerchantCommand.take_offer(gobshas, 0))
	await t.step(2)
	var got: Array[ItemInstance] = player.inventory.bag.items().filter(func(item: ItemInstance) -> bool: return item.data.id == &"leaf_pin")
	t.check("a swap takes what he wants and gives what he offers", jellies.count == 1 and got.size() == 1 and got[0].quality.label == "C", [jellies.count, got.size()])
	items.clear()
	var six: Array[ItemInstance] = _six()
	t.check("six pieces of gear can be combined", Merchant.trade_up_problem(six).is_empty(), Merchant.trade_up_problem(six))
	t.check("not five, nor with a consumable", not Merchant.trade_up_problem(six.slice(0, 5)).is_empty() and not Merchant.trade_up_problem(six.slice(0, 5) + ([ItemInstance.create(ItemTests.load_item("red_jelly"))] as Array[ItemInstance])).is_empty(), "")
	gobshas._random.seed = 5
	player.queue_merchant(MerchantCommand.trade_up(gobshas, six))
	await t.step(2)
	var after: Array[ItemInstance] = player.inventory.bag.items()
	t.check("for one random item, E or D for six of F", after.size() == 1 and after[0].quality.rank in [1, 2] and six.all(func(item: ItemInstance) -> bool: return player.inventory.find(item.uid) == null), after.map(func(item: ItemInstance) -> String: return item.title()))
	var first: StringName = after[0].data.id if after.size() == 1 else &""
	items.clear()
	six = _six()
	gobshas._random.seed = 5
	player.queue_merchant(MerchantCommand.trade_up(gobshas, six))
	await t.step(2)
	after = player.inventory.bag.items()
	t.check("the same every time from the same seed", after.size() == 1 and after[0].data.id == first, first)
	items.clear()
	# Four, so that paying leaves the stack and frees no cell.
	jellies = items.give("red_jelly")
	jellies.count = 4
	while player.inventory.pick_up(ItemInstance.create(ItemTests.load_item("leaf_pin"))):
		pass
	player.queue_merchant(MerchantCommand.take_offer(gobshas, 0))
	await t.step(2)
	t.check("with a full bag nothing changes hands", jellies.count == 4, jellies.count)
	items.clear()
	jellies = items.give("red_jelly")
	jellies.count = 3
	await t.place(MERCHANT_SPOT + Vector3(9.0, 0.05, 0.0))
	player.queue_merchant(MerchantCommand.take_offer(gobshas, 0))
	await t.step(2)
	t.check("nor from far away", jellies.count == 3, jellies.count)
	t.check("bad requests are refused", MerchantCommand.from_dict({"type": 1, "uids": [1, 2]}) == null and MerchantCommand.from_dict({"type": 1, "uids": [1, 1, 2, 3, 4, 5]}) == null and MerchantCommand.from_dict({"type": 7}) == null and MerchantCommand.from_dict({"type": 0, "offer": -1}) == null, "")
	var copy: MerchantCommand = MerchantCommand.from_dict(MerchantCommand.trade_up(gobshas, six).to_dict())
	t.check("good ones can be sent", copy != null and copy.type == MerchantCommand.Type.TRADE_UP and copy.uids.size() == 6, "")
	screen.set_open(false)
	await t.step(20)
	items.clear()
	gobshas.queue_free()
	await t.step(2)


# --- Glably's Estate ---

func _test_estate() -> void:
	t.check("the test map shares its player and menus through the shell", t.map.get_node_or_null("Shell/Player") == player and t.map.get_node("EstateDoor") is TeleportDoor, "")
	t.check("its door leads to the estate", (t.map.get_node("EstateDoor") as TeleportDoor).destination == ESTATE and ResourceLoader.exists(ESTATE), "")
	items.clear()
	player.queue_class(&"tank")
	await t.step(3)
	SaveSlots.write(TestRunner.SAVE_FILE, 0, CharacterSave.dict_of(player))
	var runner: Node = t.map.get_parent()
	runner.remove_child(t.map)
	var estate: Node = _open_estate(runner)
	await t.step(5)
	var shell: GameShell = estate.get_node("Shell") as GameShell
	var guest: Player = shell.get_node("Player") as Player
	var slots: CharacterSlots = shell.get_node("CharacterSlots") as CharacterSlots
	t.check("the estate has a pedestal for each slot", shell.pedestals.size() == SaveSlots.COUNT and shell.selection_view != null, shell.pedestals.size())
	t.check("its player waits at the spawn", guest.global_position.distance_to((estate.get_node("Spawn") as Node3D).global_position) < 1.0, guest.global_position)
	var body: Node3D = guest.get_node("BlobVisual") as Node3D
	t.check("unturned by the turned marker, so the body leans and tilts the right way", body.global_basis.is_equal_approx(Basis.IDENTITY) and (estate.get_node("Spawn") as Node3D).basis != Basis.IDENTITY, body.global_basis)
	slots.open()
	await t.step(3)
	t.check("choosing a character looks at the pedestals", slots.visible and shell.selection_view.is_current(), "")
	t.check("where each saved character stands", shell.pedestals[0].has_statue() and not shell.pedestals[1].has_statue(), "")
	slots.choose(0)
	await t.step(12)
	var top: Vector3 = shell.pedestals[0].spawn_transform().origin
	t.check("the one chosen starts on its pedestal", slots.active == 0 and guest.global_position.distance_to(top) < 0.6 and guest.character_class.id == &"tank", guest.global_position - top)
	t.check("then the camera follows it again, and its statue makes room", (shell.get_node("FollowCamera") as Camera3D).is_current() and not shell.pedestals[0].has_statue(), "")
	# The test opened the slots over the title screen, which Play would have closed.
	(shell.get_node("StartMenu") as StartMenu).visible = false
	var pedestal: Pedestal = shell.pedestals[1]
	t.check("a pedestal offers to switch the character", pedestal is Interactable and pedestal.prompt == "Switch character" and pedestal.is_in_group(Interactable.GROUP), pedestal.prompt)
	guest.interactor.interacted.emit(pedestal)
	await t.step(2)
	t.check("using it brings back the choice of characters", slots.visible and shell.selection_view.is_current(), "")
	var cancel: InputEventAction = InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	slots._unhandled_input(cancel)
	await t.step(2)
	# The camera glides back first.
	await t.step(100)
	t.check("and Escape goes back to playing the same character", not slots.visible and slots.active == 0 and (shell.get_node("FollowCamera") as Camera3D).is_current() and not (shell.get_node("StartMenu") as StartMenu).visible and (guest.input_source as LocalInputSource).input_enabled, [slots.visible, slots.active])
	var gobshas: Merchant = estate.get_node("Harbour/Gobshas") as Merchant
	await _stand(guest, gobshas.global_position + Vector3(-2.0, 0.1, 0.0))
	var prompts: WorldPrompts = shell.get_node("WorldPrompts") as WorldPrompts
	t.check("Gobshas stands at the harbour, to be talked to", guest.interactor.candidate == gobshas and prompts.talk_panel.active and (prompts.talk_panel.content as TalkPrompt).target == gobshas, guest.interactor.candidate)
	var door: TeleportDoor = estate.get_node("Castle/Rooms/GateHall/GraveyardDoor") as TeleportDoor
	await _stand(guest, door.global_position + door.global_basis.z * 1.5 + Vector3.UP * 0.1)
	t.check("so does the Gate Hall's portal", guest.interactor.candidate == door, guest.interactor.candidate)
	Travel.dry_run = true
	guest.interactor.interacted.emit(door)
	Travel.dry_run = false
	t.check("which leads to the Haunted Graveyard", Travel.last_destination == "res://scenes/maps/graveyard.tscn", Travel.last_destination)
	t.check("Pudding is there too, in the courtyard", estate.get_node_or_null("Courtyard/Pudding") is Player, "")
	estate.queue_free()
	await t.step(3)
	Travel.slot = 0
	Travel.save_path = TestRunner.SAVE_FILE
	var second: Node = _open_estate(runner)
	await t.step(12)
	var arrived: Player = second.get_node("Shell/Player") as Player
	var second_slots: CharacterSlots = second.get_node("Shell/CharacterSlots") as CharacterSlots
	var arrival: Vector3 = (second.get_node("Arrival") as Node3D).global_position
	t.check("coming through a door goes on with the same character", second_slots.active == 0 and not (second.get_node("Shell/StartMenu") as StartMenu).visible and arrived.character_class.id == &"tank", second_slots.active)
	t.check("where the door leads in, reading the same save file", arrived.global_position.distance_to(arrival) < 1.0 and Travel.slot == -1 and second_slots.save_path == TestRunner.SAVE_FILE, arrived.global_position - arrival)
	Travel.save_path = ""
	second.queue_free()
	await t.step(3)
	runner.add_child(t.map)
	await t.step(5)
	TestRunner.clear_saves()


func _open_estate(runner: Node) -> Node:
	var estate: Node = (load(ESTATE) as PackedScene).instantiate()
	(estate.get_node("Shell/StartMenu") as StartMenu).loads_settings = false
	(estate.get_node("Shell/CharacterSlots") as CharacterSlots).save_path = TestRunner.SAVE_FILE
	runner.add_child(estate)
	# Its shell draws a drop seed of its own; drops must stay the same in every run.
	LootDropper.world_seed = 1
	return estate


func _stand(who: Player, where: Vector3) -> void:
	who.set_spawn(Transform3D(Basis.IDENTITY, where))
	who.queue_respawn()
	await t.step(10)


# --- Helpers ---

func _pet() -> PetEffect:
	for effect: ItemEffect in player.effects.all():
		if effect is PetEffect:
			return effect as PetEffect
	return null


func _row_of(section: ItemCard.Section, label: String) -> ItemCard.Row:
	for row: ItemCard.Row in section.rows:
		if row.label == label:
			return row
	return null


## Returns true if the trail shows within this many frames.
func _shows(trail: ActionTrail, frames: int) -> bool:
	for i: int in frames:
		if trail.is_shown():
			return true
		await t.step(1)
	return trail.is_shown()

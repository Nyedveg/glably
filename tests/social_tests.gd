class_name SocialTests
extends RefCounted
## The other player, poking, and trading.

const MEETING: Vector3 = Vector3(-34.0, 0.05, 36.0)

var t: TestRunner
var items: ItemTests
var me: Player
var other: Player
var auto: AutoTrader
var tiers: Array[ItemQuality]


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	me = t.player
	tiers = ItemQuality.all()


func run() -> void:
	t.use_config(TestRunner.neutral_config())
	me.queue_class(&"rogue")
	await t.place(MEETING)
	items.clear()
	other = t.map.get_node("TestPlayer") as Player
	auto = other.get_node("AutoTrader") as AutoTrader
	_test_other_player()
	await _test_unhurt()
	await _test_returns()
	await _test_menu()
	await _test_nameplate()
	await _test_poke()
	await _test_nearest()
	_test_commands()
	await _test_asking()
	await _test_test_player_trades()
	auto.set_physics_process(false)
	await _test_offers()
	await _test_accepting()
	await _test_swap()
	await _test_no_room()
	await _test_endings()
	await _test_screen()
	await _test_random_trades()
	await _stop()
	items.clear()
	auto.set_physics_process(true)


# --- The other player ---

func _test_other_player() -> void:
	t.check("another player is there", other != null and other.is_in_group(Player.GROUP) and other.username == "Pudding", other)
	t.check("of a class, with a level and items", other.character_class.id == &"knight" and other.progression.level == 7 and other.inventory.equipment.items().size() >= 4 and other.inventory.bag.items().size() == 3, [other.progression.level, other.inventory.bag.items().size()])
	t.check("nobody at a keyboard controls it", other.input_source is PostInputSource, other.input_source)
	var wrong: Array[String] = []
	for player: Player in [me, other]:
		for part: String in ["BlobVisual", "HandRight", "HandLeft", "EquipmentVisual"]:
			for node: Node in player.get_node(part).find_children("*", "MeshInstance3D", true, false):
				if (node as MeshInstance3D).layers != (VisualLayers.OTHER if player == other else VisualLayers.CHARACTER):
					wrong.append("%s/%s" % [part, node.name])
	t.check("the own character is alone in the character viewer", wrong.is_empty() and me.get_node("BlobVisual").find_children("*", "MeshInstance3D", true, false).size() > 0, wrong)


func _test_unhurt() -> void:
	var before: float = other.stats.health
	other.stats.take_hit(Hit.make(50.0, DamageType.Kind.PHYSICAL, me.global_position, me, true))
	other.stats.take_hit(Hit.make(50.0, DamageType.Kind.FIRE, me.global_position, me))
	t.check("it cannot be hurt by players", other.stats.health == before and not other.stats.is_in_combat() and not me.stats.is_in_combat(), other.stats.health)
	Knockback.push(other, Vector3(6.0, 5.0, 0.0))
	await t.step(6)
	t.check("but pushed", other.velocity.length() > 3.0, other.velocity)
	await t.step(120)


func _test_returns() -> void:
	var post: Vector3 = (other.input_source as PostInputSource)._post
	other.global_position = post + Vector3(3.0, 0.0, 2.0)
	await t.step(150)
	t.check("pushed away, it walks back", Vector2(other.global_position.x - post.x, other.global_position.z - post.z).length() < 0.6, other.global_position - post)
	await t.step(30)
	t.check("and stands", other.velocity.length() < 0.3, other.velocity)
	await t.place(post + Vector3(0.0, 0.0, 3.0))
	await t.step(5)
	t.check("it looks at who comes near", other.movement.motor.facing.dot(Vector2(0.0, 1.0)) > 0.95, other.movement.motor.facing)
	await t.place(post + Vector3(3.0, 0.0, 0.0))
	await t.step(5)
	t.check("and follows with its eyes", other.movement.motor.facing.dot(Vector2(1.0, 0.0)) > 0.95, other.movement.motor.facing)


func _test_menu() -> void:
	await _meet()
	var prompts: WorldPrompts = _prompts()
	var prompt: PlayerPrompt = prompts.player_panel.content as PlayerPrompt
	t.check("next to it there is a menu", prompts.player_panel.active and prompt.other == other and not prompts.item_panel.active, me.interactor.candidate)
	t.check("with two entries", prompt.entries() == {InputActions.INTERACT: "Poke", InputActions.TRADE: "Trade"}, prompt.entries())
	await t.place(other.global_position + Vector3(0.0, 0.0, 2.6))
	t.check("further away there is none", not prompts.player_panel.active and me.interactor.candidate == null, me.interactor.candidate)


func _test_nameplate() -> void:
	var panel: WorldPanel = _prompts().nameplate_of(other)
	t.check("it has a nameplate, from further away too", panel != null and panel.active, panel)
	t.check("but not the own one", _prompts().nameplate_of(me) == null, "")
	var plate: Nameplate = panel.content as Nameplate
	var health: int = roundi(other.stats.total_max_health())
	t.check("with name and level", plate.title_text() == "Pudding 7", plate.title_text())
	t.check("and the numbers up close", plate.health_text() == "%d / %d" % [health, health], plate.health_text())
	var away: Vector3 = me.global_position
	me.global_position = other.global_position + Vector3(0.0, 0.0, 6.5)
	t.check("not from further away", plate.health_text().is_empty(), plate.health_text())
	me.global_position = away
	other.stats.health -= 30.0
	t.check("that follow", plate.health_text().begins_with(str(ceili(other.stats.health))), plate.health_text())
	other.stats.reset()
	t.check("above its head, hat included", panel.anchor.y > other.global_position.y + other.character_class.hat_height + 0.4 and Vector2(panel.anchor.x - other.global_position.x, panel.anchor.z - other.global_position.z).length() < 0.2, panel.anchor)
	t.check("it never changes sides", not plate.can_flip(), "")
	t.check("the map shows it as an ally", other.stats.team == me.stats.team, other.stats.team)
	await t.step(1)


func _test_poke() -> void:
	await _meet()
	var pokes: Array[Player] = []
	var felt: Array[Player] = []
	var on_poke: Callable = func(whom: Player) -> void: pokes.append(whom)
	var on_felt: Callable = func(by: Player) -> void: felt.append(by)
	me.interactor.poked.connect(on_poke)
	other.interactor.got_poked.connect(on_felt)
	var health: float = other.stats.health
	var where: Vector3 = other.global_position
	var hand: FloatingHand = me.get_node("HandRight") as FloatingHand
	var body: BlobVisual = other.get_node("BlobVisual") as BlobVisual
	hand.velocity = Vector3.ZERO
	t.input.interact = true
	await t.step(2)
	t.check("E pokes", pokes == [other] and felt == [me], [pokes.size(), felt.size()])
	t.check("the hand jabs at it", hand.velocity.dot(other.global_position - me.global_position) > 1.0, hand.velocity)
	t.check("the slime leans away", body._poke.length() > 1.0 and body._poke.dot(Vector2(other.global_position.x - me.global_position.x, other.global_position.z - me.global_position.z)) > 0.0, body._poke)
	await t.step(3)
	t.input.interact = false
	await t.step(1)
	t.input.interact = true
	await t.step(2)
	t.input.interact = false
	t.check("not faster than it can be felt", pokes.size() == 1, pokes.size())
	await t.step(25)
	t.input.interact = true
	await t.step(2)
	t.input.interact = false
	t.check("but again and again", pokes.size() == 2, pokes.size())
	await t.step(5)
	t.check("nothing else happens", other.stats.health == health and other.global_position.distance_to(where) < 0.02 and not other.stats.is_in_combat() and other.trading.asked_by == null and me.inventory.bag.items().is_empty(), [other.stats.health, other.global_position - where])
	t.input.cast = true
	await t.step(30)
	t.input.interact = true
	await t.step(2)
	t.check("not while casting", pokes.size() == 2, pokes.size())
	t.input.release_all()
	me.interactor.poked.disconnect(on_poke)
	other.interactor.got_poked.disconnect(on_felt)
	await t.step(30)


func _test_nearest() -> void:
	await _meet()
	var between: WorldItem = WorldItem.spawn(me.get_parent(), ItemInstance.create(ItemTests.load_item("leaf_pin")), me.global_position + Vector3(0.0, 0.0, 0.4))
	await t.step(3)
	t.check("an item that is nearer comes first", me.interactor.candidate == between and me.interactor.partner() == null, me.interactor.candidate)
	t.input.trade = true
	await t.step(2)
	t.input.trade = false
	t.check("then T does nothing", other.trading.asked_by == null, "")
	t.input.interact = true
	await t.step(2)
	t.input.interact = false
	t.check("E takes it", me.inventory.bag.items().size() == 1 and me.interactor.partner() == other, me.interactor.candidate)
	var behind: WorldItem = WorldItem.spawn(me.get_parent(), ItemInstance.create(ItemTests.load_item("leaf_pin")), me.global_position + Vector3(0.0, 0.0, 1.75))
	await t.step(3)
	t.check("one that is further away does not", me.interactor.partner() == other, me.interactor.candidate)
	behind.remove_from_group(WorldItem.GROUP)
	behind.queue_free()
	items.clear()
	await t.step(2)


# --- Trading ---

func _test_commands() -> void:
	for data: Dictionary in [{}, {"type": 9}, {"type": -1}, {"type": "x"}, {"type": 0, "uid": "y"}, {"type": 2, "revision": 1.5}, {"type": null}]:
		t.check("trade command %s is rejected" % [data], TradeCommand.from_dict(data) == null, "")
	var copy: TradeCommand = TradeCommand.from_dict(TradeCommand.accept(17).to_dict())
	t.check("trade commands survive serialisation", copy != null and copy.type == TradeCommand.Type.ACCEPT and copy.revision == 17, copy)
	var item: ItemInstance = ItemInstance.create(ItemTests.load_item("dagger"))
	copy = TradeCommand.from_dict(TradeCommand.offer(item).to_dict())
	t.check("with their item", copy.type == TradeCommand.Type.OFFER and copy.uid == item.uid, copy.uid)
	for i: int in 40:
		me.queue_trade(TradeCommand.cancel())
	t.check("no more than a few per tick", me.trading._commands.size() == Player.MAX_COMMANDS, me.trading._commands.size())
	me.queue_trade(null)
	me.trading.cancel()


func _test_asking() -> void:
	auto.set_physics_process(false)
	await _meet()
	var notices: Array[String] = []
	var listen: Callable = func(text: String) -> void: notices.append(text)
	other.inventory.message.connect(listen)
	await _press_trade()
	t.check("T asks", other.trading.asked_by == me and me.trading.session == null and notices == ["Player wants to trade"], notices)
	await _press_trade()
	t.check("asking twice does not help", notices.size() == 1 and me.trading.session == null, notices)
	await t.step(60 * 10)
	t.check("a question is forgotten after a while", other.trading.asked_by == null, other.trading.asked_by)
	await _press_trade()
	other.trading.ask(me)
	t.check("agreeing starts the trade for both", me.trading.session != null and me.trading.session == other.trading.session and other.trading.asked_by == null, "")
	t.check("the other way round as well: they ask", me.trading.session.side_of(other) == 0 and me.trading.session.partner_of(other) == me, me.trading.session.sides)
	var third: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	third.input_source = null
	me.get_parent().add_child(third)
	third.global_position = MEETING + Vector3(0.0, 20.0, 0.0)
	third.trading.ask(me)
	t.check("who is trading cannot be asked", me.trading.asked_by == null and third.trading.session == null, "")
	me.trading.ask(third)
	t.check("nor ask", third.trading.asked_by == null, "")
	await t.step(2)
	var plate: WorldPanel = _prompts().nameplate_of(third)
	t.check("whoever comes gets a nameplate", plate != null and _prompts()._nameplates.size() == 2, _prompts()._nameplates.size())
	third.trading._be_asked(me)
	third.queue_free()
	await t.step(3)
	t.check("which goes with them", not is_instance_valid(plate) and _prompts()._nameplates.size() == 1, _prompts()._nameplates.size())
	me.queue_trade(TradeCommand.cancel())
	await t.step(2)
	t.check("cancelling ends it for both", me.trading.session == null and other.trading.session == null, "")
	me.trading.ask(me)
	t.check("nobody trades with themselves", me.trading.session == null and me.trading.asked_by == null, "")
	me.trading._be_asked(other)
	t.check("the menu says so", (_prompts().player_panel.content as PlayerPrompt).entries()[InputActions.TRADE] == "Accept trade", "")
	me.trading.cancel()
	other.inventory.message.disconnect(listen)
	auto.set_physics_process(true)


func _test_test_player_trades() -> void:
	await _meet()
	var mine: ItemInstance = items.give("dagger", 3)
	var stock: Array[ItemInstance] = other.inventory.bag.items()
	await _press_trade()
	await t.step(60)
	var session: TradeSession = me.trading.session
	t.check("the test player agrees to trades", session != null, "")
	await t.step(60)
	var side: int = session.side_of(other)
	t.check("and offers one item", session.offers[side].items() == [stock[0]], session.offers[side].items().size())
	me.queue_trade(TradeCommand.offer(mine))
	await t.step(80)
	t.check("but accepts nothing on its own", not session.accepted[side], session.accepted)
	me.queue_trade(TradeCommand.accept(session.revision))
	await t.step(60)
	t.check("only after the other side", session.is_over and me.inventory.bag.find(stock[0].uid) == stock[0] and other.inventory.bag.find(mine.uid) == mine, [session.is_over, session.accepted])
	t.check("the items are the very same, with their tier", me.inventory.bag.find(stock[0].uid).quality.label == "B" and other.inventory.bag.find(mine.uid).quality == tiers[3], "")
	t.check("nothing is left or doubled", me.inventory.bag.items().size() == 1 and other.inventory.bag.items().size() == 3, [me.inventory.bag.items().size(), other.inventory.bag.items().size()])
	await t.step(40)
	items.clear()
	_restock()


func _test_offers() -> void:
	var session: TradeSession = await _begin()
	var mine: ItemInstance = items.give("dagger")
	var theirs: ItemInstance = other.inventory.bag.items()[0]
	var worn: ItemInstance = items.wear("mushroom_cap")
	var changes: Array[int] = [0]
	session.changed.connect(func() -> void: changes[0] += 1)
	me.queue_trade(TradeCommand.offer(mine))
	t.check("commands wait for the tick", not me.trading.is_offering(mine), "")
	await t.step(2)
	t.check("items of the bag can be offered", me.trading.is_offering(mine) and session.revision == 1 and changes[0] == 1, session.revision)
	t.check("and stay in it", me.inventory.bag.find(mine.uid) == mine, "")
	me.queue_trade(TradeCommand.offer(mine))
	await t.step(2)
	t.check("but only once", session.revision == 1 and session.offers[session.side_of(me)].items().size() == 1, session.revision)
	me.queue_trade(TradeCommand.offer(worn))
	me.queue_trade(TradeCommand.offer(theirs))
	me.queue_trade(TradeCommand.take_back(theirs))
	await t.step(2)
	t.check("no worn items and none of others", session.revision == 1, session.revision)
	me.queue_trade(TradeCommand.take_back(mine))
	await t.step(2)
	t.check("they can be taken back", not me.trading.is_offering(mine) and session.revision == 2, session.revision)
	me.queue_trade(TradeCommand.offer(mine))
	await t.step(2)
	me.queue_command(InventoryCommand.to_bag(mine, Vector2i(5, 3)))
	await t.step(2)
	t.check("moving one within the bag changes nothing", me.trading.is_offering(mine) and session.revision == 3, session.revision)
	me.queue_command(InventoryCommand.to_slot(mine))
	await t.step(2)
	t.check("wearing it takes it out of the offer", not me.trading.is_offering(mine) and session.offers[session.side_of(me)].items().is_empty() and session.revision == 4, session.revision)
	me.queue_command(InventoryCommand.to_bag(mine))
	await t.step(1)
	me.queue_trade(TradeCommand.offer(mine))
	await t.step(2)
	me.queue_command(InventoryCommand.drop(mine))
	await t.step(2)
	t.check("so does dropping it", session.offers[session.side_of(me)].items().is_empty(), "")
	items.clear()
	for i: int in 10:
		me.queue_trade(TradeCommand.offer(items.give("bark_vest" if i < 2 else "leaf_pin")))
	await t.step(2)
	t.check("an offer holds what fits into it", session.offers[session.side_of(me)].items().size() == 8, session.offers[session.side_of(me)].items().size())
	await _stop()
	items.clear()


func _test_accepting() -> void:
	var session: TradeSession = await _begin()
	var side: int = session.side_of(me)
	var mine: ItemInstance = items.give("dagger")
	me.queue_trade(TradeCommand.accept(session.revision))
	await t.step(2)
	t.check("nothing cannot be accepted", session.accepted == [false, false] and not session.can_accept(), session.accepted)
	me.queue_trade(TradeCommand.offer(mine))
	await t.step(2)
	me.queue_trade(TradeCommand.accept(session.revision))
	await t.step(50)
	t.check("not right after a change", session.accepted == [false, false] and session.lock_left > 0.0, session.lock_left)
	await t.step(15)
	t.check("only after a second", session.lock_left == 0.0 and session.can_accept(), session.lock_left)
	me.queue_trade(TradeCommand.accept(session.revision - 1))
	await t.step(2)
	t.check("not for what it was before", session.accepted == [false, false], session.accepted)
	me.queue_trade(TradeCommand.accept(session.revision))
	await t.step(2)
	t.check("then one side accepts", session.accepted[side] and not session.accepted[1 - side] and not session.is_over, session.accepted)
	me.queue_trade(TradeCommand.reconsider())
	await t.step(2)
	t.check("and may reconsider", session.accepted == [false, false], session.accepted)
	me.queue_trade(TradeCommand.accept(session.revision))
	await t.step(2)
	var theirs: ItemInstance = other.inventory.bag.items()[0]
	other.queue_trade(TradeCommand.offer(theirs))
	await t.step(2)
	t.check("a change of the other side takes it back", session.accepted == [false, false] and session.lock_left > 0.9, session.accepted)
	await t.step(65)
	me.queue_trade(TradeCommand.accept(session.revision))
	await t.step(2)
	other.queue_trade(TradeCommand.take_back(theirs))
	other.queue_trade(TradeCommand.accept(session.revision))
	await t.step(3)
	t.check("nobody can change and accept at once", not session.is_over and session.accepted == [false, false] and other.inventory.bag.find(theirs.uid) == theirs, session.accepted)
	await t.step(65)
	me.queue_trade(TradeCommand.accept(session.revision))
	await t.step(2)
	me.queue_command(InventoryCommand.to_slot(mine))
	other.queue_trade(TradeCommand.accept(session.revision))
	await t.step(3)
	t.check("nor take the item away while the other accepts", not session.is_over and session.accepted == [false, false] and me.inventory.find(mine.uid) == mine, session.accepted)
	await _stop()
	items.clear()


func _test_swap() -> void:
	var session: TradeSession = await _begin()
	var mine: ItemInstance = items.give("dagger", 5)
	var skin: ItemInstance = ItemInstance.create(ItemTests.load_item("baggy_skin"), tiers[9])
	skin.pattern = 321
	skin.version = 2
	me.inventory.pick_up(skin)
	var kept: ItemInstance = items.give("leaf_pin")
	var theirs: Array[ItemInstance] = other.inventory.bag.items()
	var refreshed: Array[int] = [0, 0]
	var on_me: Callable = func() -> void: refreshed[0] += 1
	var on_other: Callable = func() -> void: refreshed[1] += 1
	me.inventory.changed.connect(on_me)
	other.inventory.changed.connect(on_other)
	for item: ItemInstance in [mine, skin]:
		me.queue_trade(TradeCommand.offer(item))
	for item: ItemInstance in [theirs[0], theirs[2]]:
		other.queue_trade(TradeCommand.offer(item))
	var done: Array[bool] = []
	session.ended.connect(func(is_done: bool) -> void: done.append(is_done))
	await _accept_both(session)
	t.check("everything changes hands at once", done == [true] and me.trading.session == null and other.trading.session == null, done)
	var got: bool = me.inventory.bag.find(theirs[0].uid) == theirs[0] and me.inventory.bag.find(theirs[2].uid) == theirs[2] and other.inventory.bag.find(mine.uid) == mine and other.inventory.bag.find(skin.uid) == skin
	t.check("to the right side", got and me.inventory.bag.find(mine.uid) == null and other.inventory.bag.find(theirs[0].uid) == null, "")
	t.check("the rest stays", me.inventory.bag.find(kept.uid) == kept and other.inventory.bag.find(theirs[1].uid) == theirs[1], "")
	t.check("skins go along", other.inventory.bag.find(skin.uid).pattern == 321 and other.inventory.bag.find(skin.uid).version == 2, "")
	t.check("both inventories are told", refreshed[0] >= 1 and refreshed[1] >= 1, refreshed)
	me.inventory.changed.disconnect(on_me)
	other.inventory.changed.disconnect(on_other)
	await t.step(1)
	session = await _begin()
	var gift: ItemInstance = me.inventory.bag.find(kept.uid)
	me.queue_trade(TradeCommand.offer(gift))
	await _accept_both(session)
	t.check("gifts are possible", other.inventory.bag.find(gift.uid) == gift and session.is_over, "")
	items.clear()
	_restock()
	var alone: Array[ItemInstance] = [other.inventory.bag.items()[0]]
	t.check("nothing is swapped within one inventory", not Inventory.swap(other.inventory, alone, other.inventory, []) and other.inventory.bag.items().size() == 3, other.inventory.bag.items().size())
	t.check("nor what is not there", not Inventory.swap(me.inventory, alone, other.inventory, []) and other.inventory.bag.items().size() == 3 and me.inventory.bag.items().is_empty(), "")


func _test_no_room() -> void:
	var session: TradeSession = await _begin()
	items.clear()
	for i: int in 40:
		items.give("leaf_pin")
	t.check("the bag is full", me.inventory.bag.items().size() == 40, me.inventory.bag.items().size())
	var pan: ItemInstance = null
	for item: ItemInstance in other.inventory.bag.items():
		if item.data.id == &"frying_pan":
			pan = item
	var pin: ItemInstance = me.inventory.bag.items()[7]
	me.queue_trade(TradeCommand.offer(pin))
	other.queue_trade(TradeCommand.offer(pan))
	var notices: Array[String] = []
	var listen: Callable = func(text: String) -> void: notices.append(text)
	me.inventory.message.connect(listen)
	var mine_before: Dictionary = me.inventory.bag.snapshot()
	var theirs_before: Dictionary = other.inventory.bag.snapshot()
	await _accept_both(session)
	t.check("what does not fit is not swapped", not session.is_over and session.accepted == [false, false] and me.inventory.bag.snapshot() == mine_before and other.inventory.bag.snapshot() == theirs_before, session.accepted)
	t.check("and both are told", "No room for this trade" in notices, notices)
	me.inventory.message.disconnect(listen)
	for item: ItemInstance in me.inventory.bag.items().slice(0, 30):
		if item != pin:
			me.inventory.apply(InventoryCommand.drop(item))
	await _accept_both(session)
	t.check("with room it is", session.is_over and me.inventory.bag.find(pan.uid) == pan, session.accepted)
	items.clear()
	_restock()
	# With the small ones first, the large one would not fit any more.
	var first: Inventory = Inventory.new()
	var second: Inventory = Inventory.new()
	for owner: Inventory in [first, second]:
		t.add_child(owner)
	first.bag = InventoryGrid.new(Vector2i(2, 4))
	first.bag.place(ItemInstance.create(ItemTests.load_item("leaf_pin")), Vector2i(1, 3))
	var goods: Array[ItemInstance] = []
	for id: String in ["leaf_pin", "leaf_pin", "leaf_pin", "baggy_skin"]:
		goods.append(ItemInstance.create(ItemTests.load_item(id)))
		second.pick_up(goods.back())
	t.check("large items are placed first", Inventory.swap(first, [], second, goods) and first.bag.items().size() == 5 and second.bag.items().is_empty(), first.bag.items().size())
	first.queue_free()
	second.queue_free()
	await t.step(1)


func _test_endings() -> void:
	var session: TradeSession = await _begin()
	me.global_position = other.global_position + Vector3(0.0, 0.0, 3.6)
	await t.step(3)
	t.check("a few steps are fine", not session.is_over, "")
	me.global_position = other.global_position + Vector3(0.0, 0.0, 4.4)
	await t.step(3)
	t.check("walking away ends it", session.is_over and me.trading.session == null and other.trading.session == null, "")
	session = await _begin()
	me.queue_respawn()
	await t.step(3)
	t.check("so does a respawn", session.is_over and other.trading.session == null, "")
	session = await _begin()
	other.queue_respawn()
	await t.step(3)
	t.check("of either side", session.is_over and me.trading.session == null, "")
	session = await _begin()
	me.queue_class(&"rogue")
	await t.step(3)
	t.check("and another class", session.is_over and other.trading.session == null, "")
	items.clear()
	session = await _begin()
	var mine: ItemInstance = items.give("dagger")
	me.queue_trade(TradeCommand.offer(mine))
	await t.step(65)
	me.queue_trade(TradeCommand.cancel())
	me.queue_trade(TradeCommand.accept(session.revision))
	other.queue_trade(TradeCommand.accept(session.revision))
	await t.step(5)
	t.check("nothing changes hands afterwards", session.is_over and me.inventory.bag.find(mine.uid) == mine, "")
	var revision: int = session.revision
	session.apply(me, TradeCommand.offer(items.give("leaf_pin")))
	session.apply(me, TradeCommand.accept(session.revision))
	session.step(0.1)
	t.check("what is over stays over", session.revision == revision and session.accepted == [false, false] and me.inventory.bag.find(mine.uid) == mine, session.accepted)
	var guest: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	guest.input_source = null
	me.get_parent().add_child(guest)
	guest.global_position = other.global_position + Vector3(0.0, 0.0, -1.0)
	guest.trading.ask(other)
	other.trading.ask(guest)
	await t.step(3)
	t.check("guests can trade as well", guest.trading.session != null and guest.trading.session == other.trading.session, "")
	guest.queue_free()
	await t.step(3)
	t.check("who leaves the game leaves the trade", other.trading.session == null, "")
	var stranger: TradeSession = TradeSession.new(other, other)
	stranger.apply(me, TradeCommand.offer(mine))
	stranger.apply(me, TradeCommand.cancel())
	t.check("strangers have no say", not stranger.is_over and stranger.revision == 0, stranger.revision)
	items.clear()


func _test_screen() -> void:
	var screen: InventoryScreen = me.get_parent().get_node("InventoryScreen") as InventoryScreen
	var panel: InventoryPanel = screen.get_node("Panel") as InventoryPanel
	var trade: TradePanel = screen.get_node("Trade") as TradePanel
	var mine: ItemInstance = items.give("short_sword", 4)
	var session: TradeSession = await _begin()
	await t.step(25)
	t.check("a trade opens the inventory", screen.is_open and trade.visible and not panel.shows_equipment(), "")
	t.check("the offers stand where the equipment was", trade.rect().end.x < panel.origin().x and trade.rect().position.x >= panel.free_width() and Rect2(Vector2.ZERO, trade.size).encloses(trade.rect()), trade.rect())
	t.check("theirs above, the own below", trade.offer_rect(session.side_of(other)).end.y < trade.offer_rect(session.side_of(me)).position.y, "")
	var cards: ItemCards = screen.get_node("Cards") as ItemCards
	t.check("with room for a card beside it", panel.free_width() - ItemCards.GAP - ItemCardView.WIDTH > 0.0 and cards != null, trade.rect())
	var sword_at: Vector2 = InventoryPanel.BAG_POSITION + Vector2(me.inventory.bag.cell_of(mine)) * InventoryPanel.CELL + Vector2.ONE * 8.0
	_click(panel, sword_at + panel.origin(), MOUSE_BUTTON_RIGHT)
	await t.step(2)
	t.check("a right click offers instead of wearing", me.trading.is_offering(mine) and me.inventory.equipment.slot_of(mine) < 0, "")
	var own: Rect2 = trade.offer_rect(session.side_of(me))
	panel._mouse = own.position + Vector2(6.0, 6.0)
	t.check("offered items have a card", panel.hovered_item() == mine, panel.hovered_item())
	_click(panel, own.position + Vector2(6.0, 6.0), MOUSE_BUTTON_LEFT)
	await t.step(2)
	t.check("a click takes it back", not me.trading.is_offering(mine), "")
	_press(panel, sword_at + panel.origin(), true)
	_press(panel, own.get_center(), false)
	await t.step(2)
	t.check("it can be dragged there", me.trading.is_offering(mine), "")
	_press(panel, sword_at + panel.origin(), true)
	_press(panel, Vector2(20.0, 350.0), false)
	await t.step(2)
	t.check("and not be thrown away by accident", me.inventory.bag.find(mine.uid) == mine, "")
	other.queue_trade(TradeCommand.offer(other.inventory.bag.items()[0]))
	await t.step(2)
	var theirs: Rect2 = trade.offer_rect(session.side_of(other))
	panel._mouse = theirs.position + Vector2(6.0, 6.0)
	t.check("items of the other side have a card too", panel.hovered_item() == other.inventory.bag.items()[0], panel.hovered_item())
	_click(panel, theirs.position + Vector2(6.0, 6.0), MOUSE_BUTTON_LEFT)
	_click(panel, theirs.position + Vector2(6.0, 6.0), MOUSE_BUTTON_RIGHT)
	await t.step(2)
	t.check("but cannot be touched", session.offers[session.side_of(other)].items().size() == 1, "")
	_click(panel, trade.accept_rect().get_center(), MOUSE_BUTTON_LEFT)
	await t.step(2)
	t.check("accepting has to wait", not session.accepted[session.side_of(me)] and trade._accept_text().begins_with("Wait"), trade._accept_text())
	await t.step(65)
	t.check("then the button says so", trade._accept_text() == "Accept", trade._accept_text())
	_click(panel, trade.accept_rect().get_center(), MOUSE_BUTTON_LEFT)
	await t.step(2)
	t.check("and works", session.accepted[session.side_of(me)] and trade._accept_text() == "Accepted", session.accepted)
	_click(panel, trade.accept_rect().get_center(), MOUSE_BUTTON_LEFT)
	await t.step(2)
	t.check("a second click takes it back", not session.accepted[session.side_of(me)], session.accepted)
	_click(panel, trade.cancel_rect().get_center(), MOUSE_BUTTON_LEFT)
	await t.step(2)
	t.check("cancel ends it, the inventory stays", session.is_over and not trade.visible and screen.is_open, "")
	_click(panel, sword_at + panel.origin(), MOUSE_BUTTON_RIGHT)
	await t.step(2)
	t.check("now a right click wears again", me.inventory.equipment.slot_of(mine) >= 0, "")
	screen.set_open(false)
	await t.step(30)
	session = await _begin()
	await t.step(5)
	screen.set_open(false)
	await t.step(3)
	t.check("closing the inventory ends a trade", session.is_over and me.trading.session == null, "")
	items.clear()
	await t.step(30)


## Many random actions of both sides. No item may ever get lost, doubled or change owners unasked.
func _test_random_trades() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 20261125
	var all_items: Array[ItemInstance] = []
	for id: String in ["dagger", "bark_vest", "leaf_pin", "short_sword", "mushroom_cap", "staff", "glow_bead", "shield"]:
		all_items.append(items.give(id, random.randi_range(0, 13)))
	all_items.append_array(other.inventory.bag.items())
	var wrong: Array[String] = []
	var swaps: int = 0
	for round_index: int in 6:
		var session: TradeSession = await _begin()
		for i: int in 60:
			for player: Player in [me, other]:
				_act(player, session, random)
			await t.step(random.randi_range(1, 30))
			for item: ItemInstance in all_items:
				var owners: int = 0
				for player: Player in [me, other]:
					owners += 1 if player.inventory.bag.find(item.uid) == item else 0
					owners += 1 if player.inventory.equipment.find(item.uid) == item else 0
				if owners != 1:
					wrong.append("%s has %d owners" % [item.title(), owners])
			if session.is_over:
				swaps += 1
				break
		await _stop()
	t.check("no item is ever lost or doubled", wrong.is_empty(), wrong.slice(0, 3))
	t.check("and some did change hands", swaps >= 2, swaps)
	items.clear()
	_restock()
	await t.step(2)


func _act(player: Player, session: TradeSession, random: RandomNumberGenerator) -> void:
	var bag: Array[ItemInstance] = player.inventory.bag.items()
	var choice: int = random.randi_range(0, 9)
	if choice < 3 and not bag.is_empty():
		player.queue_trade(TradeCommand.offer(bag[random.randi() % bag.size()]))
	elif choice == 3 and not bag.is_empty():
		player.queue_trade(TradeCommand.take_back(bag[random.randi() % bag.size()]))
	elif choice == 4 and not bag.is_empty():
		player.queue_command(InventoryCommand.to_slot(bag[random.randi() % bag.size()]))
	elif choice == 5:
		player.queue_trade(TradeCommand.reconsider())
	elif choice > 5:
		player.queue_trade(TradeCommand.accept(session.revision))


# --- Helpers ---

func _prompts() -> WorldPrompts:
	return me.get_parent().get_node("WorldPrompts") as WorldPrompts


## Puts the player next to the other one.
func _meet() -> void:
	var post: Vector3 = (other.input_source as PostInputSource)._post
	other.global_position = post
	other.velocity = Vector3.ZERO
	await t.place(post + Vector3(0.0, 0.0, 1.6))
	await t.step(5)


func _press_trade() -> void:
	t.input.trade = true
	await t.step(2)
	t.input.trade = false
	await t.step(2)


## Starts a trade between the two.
func _begin() -> TradeSession:
	await _stop()
	await _meet()
	me.trading.ask(other)
	other.trading.ask(me)
	await t.step(2)
	return me.trading.session


func _stop() -> void:
	me.trading.cancel()
	other.trading.cancel()
	await t.step(2)


## Waits until accepting is possible, and lets both accept.
func _accept_both(session: TradeSession) -> void:
	await t.step(70)
	me.queue_trade(TradeCommand.accept(session.revision))
	other.queue_trade(TradeCommand.accept(session.revision))
	await t.step(4)


## Gives the test player its goods again.
func _restock() -> void:
	for item: ItemInstance in other.inventory.bag.items():
		other.inventory.bag.remove(item)
	for data: ItemData in auto.goods:
		other.inventory.pick_up(ItemInstance.create(data, auto.quality))


func _click(panel: InventoryPanel, point: Vector2, button: MouseButton) -> void:
	for is_down: bool in [true, false]:
		_button(panel, point, button, is_down)


func _press(panel: InventoryPanel, point: Vector2, is_down: bool) -> void:
	_button(panel, point, MOUSE_BUTTON_LEFT, is_down)


func _button(panel: InventoryPanel, point: Vector2, button: MouseButton, is_down: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = is_down
	event.position = point
	panel._gui_input(event)

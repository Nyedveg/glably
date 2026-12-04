class_name NetTests
extends RefCounted
## Playing with friends, without a network: what is told about a player and how a mirror shows it, nonsense from
## other machines, who may come in, names and addresses, the menus for it, going through portals together, and that a
## mirror is never simulated. Real machines joining each other are tools/net_test.sh.

const FIELD: Vector3 = Vector3(0.0, 0.05, 30.0)


## Carries what a [PlayerLink] tells straight to a [PlayerMirror], late and not all of it.
class Wire extends NetSession:
	var mirror: PlayerMirror
	var delay: float = 0.0
	## Every how many-th motion is lost, 0 for none.
	var loses: int = 0
	var sizes: Array[int] = []
	var kinds: Array[StringName] = []
	var looks: int = 0
	## Each [when, whether it is a motion, kind, arguments or bytes, told when].
	var _under_way: Array[Array] = []
	var _motions: int = 0

	func tell_motion(bytes: PackedByteArray) -> void:
		_motions += 1
		sizes.append(bytes.size())
		if loses <= 0 or _motions % loses != 0:
			_under_way.append([time + delay, true, &"", bytes, time])

	func tell_event(kind: StringName, args: Array) -> void:
		kinds.append(kind)
		_under_way.append([time + delay, false, kind, args, time])

	func tell_look(look: Dictionary) -> void:
		looks += 1
		mirror.wear(look)

	func tell_statuses(all: Array) -> void:
		mirror.carry(all)

	func id_of(_player: Player) -> int:
		return 7

	func player_of(_id: int) -> Player:
		return mirror.player

	func pass_time(delta: float) -> void:
		time += delta
		while not _under_way.is_empty() and _under_way[0][0] <= time:
			var what: Array = _under_way.pop_front()
			if what[1]:
				mirror.receive(PlayerMotion.unpack(what[3] as PackedByteArray))
			else:
				mirror.hear(what[4] as float, what[2] as StringName, what[3] as Array)


var t: TestRunner
var player: Player
var shell: GameShell


func _init(runner: TestRunner) -> void:
	t = runner
	player = t.player


func run() -> void:
	shell = player.get_parent() as GameShell
	t.use_config(TestRunner.neutral_config())
	ItemTests.new(t).clear()
	await t.place(FIELD)
	await _test_motion()
	_test_names()
	_test_letting_in()
	_test_finding()
	await _test_mirror()
	await _test_mirror_gear()
	await _test_mirror_untouched()
	await _test_nonsense()
	await _test_party()
	await _test_shared_things()
	_test_told_hits()
	_test_told_names()
	await _test_who_decides()
	await _test_shown_enemy()
	await _test_shown_shots()
	await _test_innate()
	_test_typing()
	_test_menus()
	await _test_class_after_death()
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	ItemTests.new(t).clear()
	player.queue_class(&"assassin")
	await t.place(TestRunner.OPEN_GROUND)


func _wire(delay: float = 0.0, loses: int = 0) -> Wire:
	var body: Player = (load(NetSession.MIRROR_SCENE) as PackedScene).instantiate() as Player
	body.position = player.global_position
	var wire: Wire = Wire.new()
	wire.mirror = body.get_node("Mirror") as PlayerMirror
	wire.mirror.session = wire
	wire.delay = delay
	wire.loses = loses
	shell.add_child(body)
	var link: PlayerLink = PlayerLink.new()
	link.name = "TestLink"
	link.player = player
	link.session = wire
	player.add_child(link)
	wire.mirror.wear(link.look)
	return wire


func _cut(wire: Wire) -> void:
	wire.mirror.player.free()
	player.get_node("TestLink").free()
	wire.free()


func _pass(wire: Wire, ticks: int) -> void:
	for i: int in ticks:
		await t.step(1)
		wire.pass_time(1.0 / 60.0)


func _test_motion() -> void:
	t.input.move = TestRunner.EAST
	await t.step(20)
	var told: PlayerMotion = PlayerMotion.of(player, 12.345)
	told.flags |= PlayerMotion.Flag.AT_LEDGE | PlayerMotion.Flag.DOWN
	told.contact = Vector3(1.0, 2.0, 3.0)
	told.contact_normal = Vector3(0.6, 0.0, -0.8)
	told.down_left = 17.5
	var bytes: PackedByteArray = told.pack()
	var read: PlayerMotion = PlayerMotion.unpack(bytes)
	t.input.release_all()
	t.check("a motion takes at most 66 bytes", bytes.size() == PlayerMotion.LARGEST, bytes.size())
	t.check("a motion comes back as it was", read != null and absf(read.time - 12.345) < 0.001 and read.position.is_equal_approx(told.position)
		and read.velocity.distance_to(told.velocity) < 0.02 and read.look.angle_to(told.look) < 0.001 and read.state == told.state and read.flags == told.flags
		and read.facing.distance_to(told.facing) < 0.001 and absf(read.health - told.health) < 0.1, read)
	t.check("with the ledge and the time left while down", read != null and read.contact == told.contact and read.contact_normal.distance_to(told.contact_normal) < 0.001 and absf(read.down_left - 17.5) < 0.1, read)
	told.flags = 0
	t.check("and 46 without", told.pack().size() == PlayerMotion.SMALLEST, told.pack().size())
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 5
	var sane: bool = true
	for i: int in 400:
		var noise: PackedByteArray = PackedByteArray()
		for j: int in random.randi_range(0, 90):
			noise.append(random.randi() % 256)
		var found: PlayerMotion = PlayerMotion.unpack(noise)
		sane = sane and (found == null or (found.position.is_finite() and found.velocity.is_finite() and found.health >= 0.0))
	t.check("noise is no motion, or a harmless one", sane and PlayerMotion.unpack(PackedByteArray()) == null and PlayerMotion.unpack(bytes.slice(0, 50)) == null, sane)
	told.position.x = INF
	t.check("nobody is at infinity", PlayerMotion.unpack(told.pack()) == null, "")
	for state: StringName in player.movement._states:
		t.check("the movement state %s has a number" % state, state in PlayerMotion.STATES, state)


func _test_names() -> void:
	t.check("names are cut to what the font shows", NetSession.clean_name("  Nia\n\tthe \u4e00Very Long Name") == "Niathe Very Lo" and NetSession.clean_name(" \n") == NetSession.DEFAULT_NAME,
		NetSession.clean_name("  Nia\n\tthe \u4e00Very Long Name"))
	var lost: Array[String] = []
	for file: String in ResourceLoader.list_directory(NetCheck.ATTACKS.trim_suffix("/")):
		var attack: AttackData = load(NetCheck.ATTACKS + file) as AttackData
		if attack != null and NetSession.attack_of(NetSession.name_of(attack)) != attack:
			lost.append(file)
	t.check("every attack is found by its name", lost.is_empty(), lost)
	t.check("nothing else is", NetSession.attack_of("../items/crown") == null and NetSession.attack_of("") == null and NetSession.name_of(null).is_empty(), "")
	lost.clear()
	for file: String in ResourceLoader.list_directory(NetCheck.STATUSES.trim_suffix("/")):
		var status: StatusData = load(NetCheck.STATUSES + file) as StatusData
		if status != null and String(status.id) != file.get_basename():
			lost.append(file)
	t.check("every status is found by its id", lost.is_empty(), lost)
	t.check("only maps of the game are gone to", NetSession.is_map("res://scenes/maps/estate.tscn") and not NetSession.is_map("res://scenes/player/player.tscn")
		and not NetSession.is_map("res://scenes/maps/../player/player.tscn") and not NetSession.is_map("res://scenes/maps/none.tscn") and not NetSession.is_map(""), "")


func _test_letting_in() -> void:
	var greeting: Dictionary = NetSession.greeting()
	var other: Dictionary = greeting.duplicate()
	other["protocol"] = NetSession.protocol + 1
	var modded: Dictionary = greeting.duplicate()
	modded["items"] = 1
	t.check("the same version comes in", NetSession.refusal(greeting, 1).is_empty() and NetSession.refusal(greeting, 5).is_empty(), NetSession.refusal(greeting, 1))
	t.check("six play, a seventh does not", NetSession.refusal(greeting, 6) == "That game is full", NetSession.refusal(greeting, 6))
	t.check("another version does not", not NetSession.refusal(other, 1).is_empty() and not NetSession.refusal(modded, 1).is_empty()
		and not NetSession.refusal({}, 1).is_empty() and not NetSession.refusal({"protocol": "1", "items": []}, 1).is_empty(), "")
	t.check("no address is none", not NetSession.join(shell, "").is_empty() and not NetSession.join(shell, "a:b:c").is_empty() and not NetSession.join(shell, "host:99999").is_empty() and NetSession.current == null, "")


func _test_finding() -> void:
	var finder: LanFinder = LanFinder.new()
	finder.hear(JSON.stringify({"game": "glably", "protocol": 1, "name": "Nia", "players": 2, "port": 24545}).to_utf8_buffer(), "192.168.0.9")
	var game: LanFinder.Game = finder.games.get("192.168.0.9:24545")
	t.check("a game called out is listed", game != null and game.host == "Nia" and game.players == 2 and game.port == 24545, finder.games.keys())
	for noise: String in ["", "{", "[]", "{\"game\": \"other\", \"port\": 5}", "{\"game\": \"glably\", \"port\": 0}", "{\"game\": \"glably\", \"port\": \"x\"}", "{\"game\": \"glably\", \"port\": 1e99}"]:
		finder.hear(noise.to_utf8_buffer(), "192.168.0.8")
	t.check("and nothing else", finder.games.size() == 1, finder.games.keys())
	for i: int in 40:
		finder.hear(JSON.stringify({"game": "glably", "port": 1000 + i}).to_utf8_buffer(), "192.168.0.7")
	t.check("nor a list without end", finder.games.size() == LanFinder.MAX_GAMES, finder.games.size())
	finder.free()


## A run with jumps, seen 80 ms late and with every fifth motion lost.
func _test_mirror() -> void:
	var wire: Wire = _wire(0.08, 5)
	var other: Player = wire.mirror.player
	var landed: Array[float] = []
	var jumps: Array[bool] = []
	other.movement.motor.landed.connect(func(speed: float) -> void: landed.append(speed))
	other.movement.motor.jumped.connect(func() -> void: jumps.append(other.touches_floor()))
	var struck: Array[AttackData] = []
	other.combat.attack_struck.connect(func(_hand: CombatController.Hand, attack: AttackData) -> void: struck.append(attack))
	var ways: Array[Vector3] = []
	var worst: float = 0.0
	var jerk: float = 0.0
	var last: Vector3 = other.global_position
	for i: int in 200:
		t.input.move = TestRunner.EAST if i < 90 else (TestRunner.WEST if i < 180 else Vector2.ZERO)
		t.input.jump = i in range(30, 40) or i in range(100, 110)
		t.input.attack = i in range(60, 62)
		await _pass(wire, 1)
		ways.append(player.global_position)
		if i > 40:
			# Where the player was when that was told: about a tenth of a second and the way here ago.
			var nearest: float = INF
			for back: int in range(6, 18):
				nearest = minf(nearest, ways[i - back].distance_to(other.global_position))
			worst = maxf(worst, nearest)
			jerk = maxf(jerk, last.distance_to(other.global_position))
		last = other.global_position
	await _pass(wire, 30)
	t.input.release_all()
	t.check("a mirror goes the way the player went", worst < 0.35, worst)
	t.check("without jerks", jerk < 0.45, jerk)
	t.check("and ends up where the player is", other.global_position.distance_to(player.global_position) < 0.05, other.global_position.distance_to(player.global_position))
	t.check("its jumps are heard, off the floor", jumps == [true, true], jumps)
	t.check("its landings too", landed.size() >= 2 and landed[0] > 3.0, landed)
	t.check("and its strike", struck.size() == 1, struck.size())
	t.check("30 motions a second", absi(wire.sizes.size() - 115) <= 1, wire.sizes.size())
	var stands: bool = other.movement.motor.on_floor and other.movement.current == player.movement.current
	t.check("it stands as the player stands", stands and other.input_source == null and other.tick == 0, other.movement.current)
	t.input.crouch = true
	t.input.attack_alt = true
	await _pass(wire, 25)
	t.check("it crouches and zooms along", other.movement.motor.crouch.crouched == player.movement.motor.crouch.crouched and other.combat.is_zooming == player.combat.is_zooming and player.movement.motor.crouch.crouched, "")
	t.input.release_all()
	player.interactor.poked.emit(other)
	var poked: Array[Player] = []
	other.interactor.got_poked.connect(func(by: Player) -> void: poked.append(by))
	await _pass(wire, 20)
	t.check("a poke arrives", poked.size() == 1, poked.size())
	_cut(wire)


func _test_mirror_gear() -> void:
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	player.queue_class(&"tank")
	await t.step(3)
	player.progression.queue_level(9)
	await t.step(2)
	var wire: Wire = _wire()
	var other: Player = wire.mirror.player
	await _pass(wire, 12)
	t.check("a mirror is the same class and level", other.character_class.id == &"tank" and other.progression.level == 9, other.progression.level)
	t.check("with the same gear and none of the bag", other.inventory.equipment.get_item(Equipment.Slot.WEAPON_RIGHT) != null and other.inventory.bag.items().is_empty(), other.inventory.equipment.items().size())
	t.check("and the same health and size", is_equal_approx(other.stats.total_max_health(), player.stats.total_max_health()) and is_equal_approx(other.stats.total_size(), player.stats.total_size()), other.stats.total_max_health())
	var changes: Array[Equipment.Slot] = []
	other.inventory.equipment_changed.connect(func(slot: Equipment.Slot, _item: ItemInstance) -> void: changes.append(slot))
	var before: int = wire.looks
	player.inventory.wear_from_ground(ItemInstance.create(load("res://resources/items/pill_bug.tres") as ItemData, ItemQuality.all()[4]))
	await _pass(wire, 12)
	t.check("new gear is told once, and only it changes", changes == [Equipment.Slot.PET] and wire.looks == before + 1, [changes, wire.looks - before])
	player.inventory.pick_up(ItemInstance.create(load("res://resources/items/crown.tres") as ItemData))
	await _pass(wire, 5)
	t.check("what goes into the bag is nobody's business", wire.looks == before + 1, wire.looks - before)
	t.input.move = TestRunner.EAST
	await _pass(wire, 60)
	t.input.release_all()
	await _pass(wire, 30)
	var pet: PetEffect = other.effects.all().filter(func(effect: ItemEffect) -> bool: return effect is PetEffect)[0]
	t.check("its pet follows it", pet.positions[0].distance_to(other.global_position) < 2.5, pet.positions[0].distance_to(other.global_position))
	player.statuses.apply(load("res://resources/statuses/shelled.tres") as StatusData, player)
	await _pass(wire, 3)
	t.check("its statuses are seen", other.statuses.has(&"shelled") and other.statuses.all()[0].time_left > 0.0, other.statuses.all().size())
	player.statuses.remove(&"shelled")
	await _pass(wire, 3)
	t.check("and gone with the player's", not other.statuses.has(&"shelled"), "")
	_cut(wire)
	t.use_config(TestRunner.neutral_config())


## Nothing here decides about someone who plays elsewhere.
func _test_mirror_untouched() -> void:
	var wire: Wire = _wire()
	var other: Player = wire.mirror.player
	player.stats.take_damage(30.0)
	await _pass(wire, 20)
	var health: float = other.stats.health
	t.check("a wound is seen", absf(health - player.stats.health) < 1.0 and health < other.stats.total_max_health(), health)
	other.stats.take_damage(10.0)
	other.stats.heal(10.0)
	other.statuses.apply(load("res://resources/statuses/burning.tres") as StatusData)
	t.check("hits, heals and statuses do nothing to a mirror", other.stats.health == health and other.statuses.all().is_empty() and not other.stats.spend_gloop(1.0), other.stats.health)
	player.trading.ask(other)
	t.check("without a game with friends nobody is asked to trade", player.trading.session == null and other.trading.asked_by == null, "")
	var prompt: PlayerPrompt = PlayerPrompt.new()
	prompt.other = other
	t.check("the prompt offers to poke and to trade, which a game with friends carries", prompt.entries().keys() == [InputActions.INTERACT, InputActions.TRADE], prompt.entries())
	prompt.free()
	player.stats.reset()
	player.stats.die()
	await _pass(wire, 15)
	prompt = PlayerPrompt.new()
	prompt.other = other
	t.check("beside someone down it offers to help", prompt.entries() == {InputActions.INTERACT: "Hold to help up"}, prompt.entries())
	prompt.free()
	t.check("down is seen, with the time left", other.is_downed() and absf(other.down_left - player.down_left) < 0.5 and other.stats.is_dead(), other.down_left)
	player.queue_respawn()
	await _pass(wire, 20)
	t.check("and back up", not other.is_downed() and not other.stats.is_dead() and other.global_position.distance_to(player.global_position) < 0.2, other.down_left)
	_cut(wire)
	await t.place(FIELD)


func _test_nonsense() -> void:
	var wire: Wire = _wire()
	var other: Player = wire.mirror.player
	await _pass(wire, 12)
	for kind: StringName in [&"jumped", &"wall_jumped", &"landed", &"dashed", &"poked", &"consumed", &"attack_started", &"attack_struck", &"primed", &"blocked", &"tokens", &"damaged", &"struck", &"nothing"]:
		for args: Array in [[], [null], ["x", 5, {}], [-1, "../../x", 99], [NAN, 99, true], [Vector3(INF, 0.0, 0.0), 0, false]]:
			wire.mirror.hear(wire.mirror.moment(), kind, args)
	wire.mirror.hear(NAN, &"jumped", [true])
	wire.mirror.wear({})
	wire.mirror.wear({"class": "wizard", "worn": 5})
	wire.mirror.carry([5, [], ["x"], ["../x", 1.0, 1.0, 1, 0, 0], ["burning", "1", 1.0, 1, 0, 0], ["burning", 1.0, 1.0, 1]])
	await _pass(wire, 10)
	t.check("nonsense does nothing", other.combat.current == null and other.statuses.all().is_empty() and other.character_class.id == player.character_class.id, "")
	for i: int in 2000:
		wire.mirror.hear(1.0e9, &"jumped", [true])
	t.check("and does not pile up", wire.mirror._events.size() <= PlayerMirror.MAX_WAITING, wire.mirror._events.size())
	_cut(wire)


## Portals with friends: the host counts who stands at one, and all go together.
func _test_party() -> void:
	var was_dry: bool = Travel.dry_run
	Travel.dry_run = true
	Travel.last_destination = ""
	var estate: String = "res://scenes/maps/estate.tscn"
	shell.get_slots().home_map = estate
	var door: TeleportDoor = (load(TeleportDoor.SCENE) as PackedScene).instantiate() as TeleportDoor
	door.destination = estate
	door.sign_text = "Somewhere"
	shell.add_child(door)
	door.global_position = player.global_position + Vector3(0.0, 0.0, -1.5)
	shell._on_interacted(door)
	t.check("alone a portal is gone through at once", Travel.last_destination == estate and not NetSession.is_shared() and ReadyLine.text().is_empty(), Travel.last_destination)
	var wire: Wire = _wire()
	var friend: Player = wire.mirror.player
	var session: NetSession = _game(true)
	session.process_mode = Node.PROCESS_MODE_DISABLED
	session._shell = shell
	session.party = Party.new()
	session.party.session = session
	session.add_child(session.party)
	shell.get_tree().root.add_child(session)
	var party: Party = session.party
	Travel.last_destination = ""
	shell._on_interacted(door)
	t.check("and so it is in a game without friends in it", NetSession.is_shared() and not session.holds_map() and Travel.last_destination == estate and session.trip == 1 and not party.waits, [Travel.last_destination, session.trip])
	var come: Callable = func() -> void:
		var guest: NetSession.Guest = NetSession.Guest.new()
		guest.id = 5
		guest.mirror = wire.mirror
		session._accepted[5] = true
		session.guests[5] = guest
		friend.global_position = door.global_position
		Travel.last_destination = ""
	come.call()
	shell._on_interacted(door)
	t.check("with a friend here it says that one is ready", Travel.last_destination.is_empty() and ReadyLine.text() == "Somewhere: 1 of 2 ready", ReadyLine.text())
	var here: Vector3 = player.global_position
	player.global_position += Vector3(0.0, 0.0, 12.0)
	party._count()
	t.check("walking away takes it back", ReadyLine.text().is_empty() and Travel.last_destination.is_empty(), ReadyLine.text())
	player.global_position = here
	door.take_ask(friend, &"ready", [])
	t.check("a friend is ready", ReadyLine.text() == "Somewhere: 1 of 2 ready", ReadyLine.text())
	party.use(door)
	t.check("then all go, with one seed and their number", Travel.last_destination == estate and session.trip == 2 and session.invitation["seed"] > 0 and session.invitation["players"] == 2 and ReadyLine.text().is_empty(), session.invitation)
	t.check("the dark waits for them", Party.is_waiting() and session.guests.is_empty(), "")
	party._wait(Party.GATHER_TIME * 0.5)
	t.check("a while", Party.is_waiting(), "")
	party._wait(Party.GATHER_TIME)
	t.check("but not for ever", not Party.is_waiting(), "")
	come.call()
	session._accepted[6] = true
	door.take_ask(friend, &"ready", [])
	party.use(door)
	t.check("nobody is left behind who is still on the way", Travel.last_destination.is_empty() and ReadyLine.text() == "Somewhere: 2 of 3 ready", ReadyLine.text())
	session._accepted.erase(6)
	session.trip = 2
	friend.is_gone = true
	party._count()
	t.check("who is gone for good is not asked", Travel.last_destination == estate and session.trip == 3, Travel.last_destination)
	party.waits = false
	come.call()
	party._watch_over(Party.MOURNING + 1.0)
	t.check("while one lives the run goes on", Travel.last_destination.is_empty(), "")
	player.is_gone = true
	party._watch_over(Party.MOURNING * 0.5)
	t.check("when nobody lives there is a moment", Travel.last_destination.is_empty(), "")
	party._watch_over(Party.MOURNING * 0.6)
	t.check("and all go home", Travel.last_destination == estate, Travel.last_destination)
	player.is_gone = false
	party.waits = false
	come.call()
	var stone: ConsumableData = load("res://resources/items/warp_stone.tres") as ConsumableData
	var portals: Callable = func() -> Array: return shell.find_children("*", "TeleportDoor", false, false).filter(func(node: Node) -> bool: return node != door)
	party.warp("res://scenes/maps/graveyard.tscn")
	t.check("a warp stone leads nowhere but home", stone.is_useful(player) and (portals.call() as Array).is_empty(), "")
	party.warp(estate)
	var opened: Array = portals.call()
	t.check("and leaves a portal there for all", opened.size() == 1 and (opened[0] as TeleportDoor).destination == estate and (opened[0] as TeleportDoor).sign_text == Party.HOME_TEXT and Travel.last_destination.is_empty(), opened.size())
	NetSession.current = null
	for portal: Node in opened + [door]:
		portal.free()
	session.free()
	_cut(wire)
	shell.get_slots().home_map = ""
	Travel.dry_run = was_dry
	var invitation: Dictionary = shell.invitation()
	t.check("the host tells which map it is", invitation["map"] == "res://scenes/maps/test_map.tscn" and not invitation.has("seed"), invitation)
	await t.step(1)


## Items, chests, graves and portals as several machines have them.
func _test_shared_things() -> void:
	var pin: ItemInstance = ItemInstance.create(ItemTests.load_item("leaf_pin"))
	var lying: WorldItem = WorldItem.put(shell, pin, player.global_position + Vector3(3.0, 0.0, 0.0))
	t.check("an item on the ground is taken once", lying.take() == pin and lying.take() == null, "")
	var bag: Inventory = player.inventory
	var before: int = bag.bag.items().size()
	t.check("asking whether it fits takes nothing", bag.can_take(pin, false) and bag.can_take(pin, true) and bag.bag.items().size() == before, bag.bag.items().size())
	while bag.pick_up(ItemInstance.create(ItemTests.load_item("leaf_pin"))):
		pass
	t.check("and a full bag says no", not bag.can_take(pin, false) and bag.can_take(pin, true), "")
	ItemTests.new(t).clear()
	var session: NetSession = _game(false)
	t.check("a guest puts nothing on the ground by itself", WorldItem.spawn(shell, pin, player.global_position) == null, "")
	var chest: LootChest = (load("res://scenes/props/loot_chest.tscn") as PackedScene).instantiate() as LootChest
	shell.add_child(chest)
	chest.open()
	t.check("nor does it open a chest", not chest.is_open, "")
	for nonsense: Array in [[], [1, 2], [false, "x"], [true], [null, null]]:
		chest.take_net_state(nonsense)
	chest.take_net_state([false, 999])
	t.check("nonsense leaves a chest as it is", not chest.is_open and chest.best_quality() == ItemQuality.all()[-1], "")
	chest.take_net_state([false, 3])
	t.check("it glows as the host says", chest.best_quality() == ItemQuality.all()[3] and chest.net_state() == [false, 3], chest.net_state())
	chest.take_net_state([true, -1])
	t.check("and is open when the host says so", chest.is_open and not chest.is_in_group(Interactable.GROUP), "")
	var grave: DugGrave = (load("res://scenes/props/graveyard/dug_grave.tscn") as PackedScene).instantiate() as DugGrave
	shell.add_child(grave)
	grave.search(player)
	t.check("a guest only asks to search a grave", not grave.is_searched and grave.net_state().is_empty(), "")
	grave.take_net_state([true])
	t.check("and sees it searched", grave.is_searched and grave.net_state() == [true], "")
	var portal: TeleportDoor = (load(TeleportDoor.SCENE) as PackedScene).instantiate() as TeleportDoor
	portal.destination = "res://scenes/maps/estate.tscn"
	shell.add_child(portal)
	for nonsense: Array in [[], ["x", "y"], ["res://scenes/maps/../maps/estate.tscn", "y"], [5, 5], ["res://scenes/items/dagger.tscn", "y"]]:
		portal.take_net_state(nonsense)
	t.check("a portal leads only to maps of the game", portal.destination == "res://scenes/maps/estate.tscn" and portal.sign_text.is_empty(), [portal.destination, portal.sign_text])
	NetSession.current = null
	session.free()
	for thing: Node in [chest, grave, portal]:
		thing.free()
	var made: Array[Interactable] = []
	for path: String in ["", "x", "res://scenes/props/../props/loot_chest.tscn", "res://scenes/enemies/skeleton.tscn", "res://scenes/props/rock.tscn"]:
		made.append(NetCheck.interactable_of(path))
	var good: Interactable = NetCheck.interactable_of("res://scenes/props/loot_chest.tscn")
	t.check("only chests and portals are brought", made.all(func(one: Interactable) -> bool: return one == null) and good is LootChest, made)
	good.free()
	t.check("a whole number is one or nothing", NetCheck.whole(5) == 5 and NetCheck.whole(5.5) == 0 and NetCheck.whole("5") == 0 and NetCheck.whole(null) == 0, "")
	var scaling: DungeonScaling = load("res://resources/dungeons/graveyard_scaling.tres") as DungeonScaling
	t.check("more drops for more players, none more alone", scaling.drops_bonus(1) == 0.0 and is_equal_approx(scaling.drops_bonus(3), scaling.drops_per_player * 2.0) and LootDropper.party_bonus == 0.0, scaling.drops_bonus(3))
	await t.step(2)


## Going home with nothing but a choice: the new character counts, also when the world sets everyone back.
func _test_class_after_death() -> void:
	player.queue_perish()
	await t.step(2)
	player.queue_respawn()
	player.queue_class(&"tank")
	await t.step(2)
	t.check("a class chosen after death is the one played", not player.is_gone and player.character_class.id == &"tank", player.character_class.id)
	var over: GameOverScreen = shell.get_node("GameOver") as GameOverScreen
	t.check("alone there is nobody to watch", not over.watch_next() and over.watched == null, over.watched)
	over.visible = false
	over.hud.visible = true
	ClassSelect.set_controls(player, null, true)


func _test_told_hits() -> void:
	var hit: Hit = Hit.make(12.5, DamageType.Kind.FIRE, Vector3(1.0, 2.0, 3.0), null, true)
	hit.team = &"players"
	hit.is_melee = true
	hit.is_weapon = true
	hit.status = load("res://resources/statuses/burning.tres") as StatusData
	hit.status_power = 1.5
	hit.chain_count = 3
	hit.chain_radius = 5.0
	hit.chain_share = 0.5
	hit.rider = Hit.make(3.0, DamageType.Kind.POISON, Stats.NO_SOURCE)
	var read: Hit = Hit.from_told(bytes_to_var(var_to_bytes(hit.told())) as Array, player)
	t.check("a hit comes back as it was", read != null and read.amount == 12.5 and read.type == DamageType.Kind.FIRE and read.is_critical and read.source == hit.source
		and read.team == &"players" and read.is_melee and read.is_weapon and not read.over_time and read.status == hit.status and read.status_power == 1.5, read)
	t.check("with its chain, its rider and the one who dealt it", read != null and read.attacker == player and read.chain_count == 3 and read.chain_radius == 5.0
		and read.rider != null and read.rider.amount == 3.0 and read.rider.source == Stats.NO_SOURCE and read.rider.rider == null, read)
	var wrong: Array[Array] = [[], [1], hit.told().slice(0, 12)]
	for index: int in hit.told().size():
		var told: Array = hit.told()
		told[index] = {}
		wrong.append(told)
	for entry: Array in [[0, NAN], [0, "5"], [1, 99], [2, [true]], [3, Vector3(INF, 0.0, 0.0)]]:
		var told: Array = hit.told()
		told[entry[0]] = entry[1]
		wrong.append(told)
	t.check("nonsense is no hit", wrong.all(func(told: Array) -> bool: return Hit.from_told(told, null) == null), wrong.size())
	var greedy: Array = hit.told()
	greedy[0] = 1.0e30
	greedy[5] = "../items/crown"
	greedy[9] = 100000
	var tamed: Hit = Hit.from_told(greedy, null)
	t.check("and a greedy one is cut down", tamed != null and tamed.amount <= 1.0e7 and tamed.status == null and tamed.chain_count <= 20, tamed)


## What is told by the name of its file is found again.
func _test_told_names() -> void:
	var lost: Array[String] = []
	for folder: String in [NetCheck.SHOTS, NetCheck.SPELLS, NetCheck.SOUNDS]:
		for file: String in ResourceLoader.list_directory(folder.trim_suffix("/")):
			var found: Resource = load(folder + file)
			if found != null and NetCheck.resource_of(folder, NetCheck.name_of(found, folder)) != found:
				lost.append(folder + file)
	t.check("every shot, spell and sound is found by its name", lost.is_empty(), lost)
	var bodies: Array[Node] = []
	for path: String in ["res://scenes/enemies/skeleton.tscn", "res://scenes/familiars/bear.tscn", "res://scenes/enemies/skeleton_model.tscn", "res://scenes/enemies/../player/player.tscn", "res://scenes/player/player.tscn", "res://scenes/enemies/none.tscn", ""]:
		bodies.append(NetCheck.enemy_of(path))
	t.check("enemies and familiars are made, nothing else", bodies[0] is Enemy and bodies[1] is Familiar and bodies.slice(2).all(func(body: Node) -> bool: return body == null), bodies)
	bodies[0].free()
	bodies[1].free()
	var shot: ProjectileData = load("res://resources/projectiles/arrow.tres") as ProjectileData
	var farther: ProjectileData = shot.ranged(1.5)
	t.check("a shot with more range knows the file it came from", farther.origin == shot.resource_path and farther.origin_factor == 1.5, [farther.origin, farther.origin_factor])


## A game of which this machine is a guest, or the host. Nothing is sent: there is nobody else.
func _game(as_host: bool) -> NetSession:
	var session: NetSession = NetSession.new()
	session.is_hosting = as_host
	session.invitation = {} if as_host else {"map": "res://scenes/maps/test_map.tscn"}
	NetSession.current = session
	return session


func _test_who_decides() -> void:
	var wire: Wire = _wire()
	var friend: Player = wire.mirror.player
	var dummy: Node3D = t.map.find_children("*", "TrainingDummy", true, false)[0] as Node3D
	t.check("alone everything here is one's own", NetSession.decides(player) and NetSession.decides(dummy) and NetSession.decides(null) and not NetSession.decides(friend), "")
	var session: NetSession = _game(true)
	t.check("a host decides about itself and the world", NetSession.decides(player) and NetSession.decides(dummy) and not NetSession.decides(friend), "")
	var builds: Array[Node3D] = []
	for by: Player in [player, friend]:
		var body: Node3D = Node3D.new()
		var build: Build = Build.new()
		build.name = "Build"
		build.owner_player = by
		body.add_child(build)
		builds.append(body)
	t.check("but not about what a friend built", NetSession.decides(builds[0]) and not NetSession.decides(builds[1]), "")
	session.free()
	session = _game(false)
	t.check("a guest decides about itself and what it built", NetSession.decides(player) and not NetSession.decides(dummy) and NetSession.decides(builds[0]) and not NetSession.decides(builds[1]) and NetSession.is_guest(), "")
	NetSession.current = null
	session.free()
	for body: Node3D in builds:
		body.free()
	_cut(wire)
	await t.step(1)


## An enemy as a guest has it: the host's word is all there is.
func _test_shown_enemy() -> void:
	var host_one: Enemy = (load("res://scenes/enemies/skeleton.tscn") as PackedScene).instantiate() as Enemy
	host_one.posted = true
	host_one.position = player.global_position + Vector3(0.0, 0.0, -6.0)
	shell.add_child(host_one)
	host_one.strengthen(2.0, 0.5)
	await t.step(5)
	var birth: Dictionary = bytes_to_var(var_to_bytes(host_one.net_birth())) as Dictionary
	var values: PackedFloat32Array = host_one.net_values()
	var full: float = Stats.find_in(host_one).total_max_health()
	host_one.free()
	var session: NetSession = _game(false)
	var shown: Enemy = NetCheck.enemy_of("res://scenes/enemies/skeleton.tscn") as Enemy
	shown.take_net_birth(birth)
	shown.position = player.global_position + Vector3(0.0, 0.0, -2.0)
	shell.add_child(shown)
	var stats: Stats = Stats.find_in(shown)
	t.check("an enemy is made as the host's is", shown.posted and is_equal_approx(stats.total_max_health(), full) and is_equal_approx(stats.innate.damage_dealt, 0.5), [stats.total_max_health(), full])
	var at: Vector3 = shown.global_position
	await t.step(40)
	t.check("it does nothing by itself", shown.global_position == at and not shown.is_physics_processing() and stats.mirrored, shown.global_position - at)
	var hits: Array[float] = []
	var deaths: Array[bool] = []
	var counted: Array[float] = []
	stats.damaged.connect(func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: hits.append(amount))
	stats.died.connect(func() -> void: deaths.append(true))
	player.records.hit_one.connect(func(counts: Hit, _victim: Stats) -> void: counted.append(counts.amount))
	var dealt: float = player.records.damage_dealt
	var hit: Hit = Hit.make(10.0, DamageType.Kind.PHYSICAL, player.global_position, player)
	stats.take_hit(hit)
	stats.take_damage(1.0e5)
	Statuses.find_in(shown).apply(load("res://resources/statuses/burning.tres") as StatusData, player)
	Knockback.push(shown, Vector3.UP * 9.0)
	stats.die()
	t.check("nothing done to it here changes it", stats.health == full and Statuses.find_in(shown).all().is_empty() and shown.velocity == Vector3.ZERO and deaths.is_empty() and player.records.damage_dealt == dealt, [stats.health, full])
	stats.show_hit(hit)
	t.check("the own hit shows its number at once", hits.size() == 1 and hits[0] > 0.0 and stats.health == full, hits)
	stats.reward(hit, 8.0, false)
	t.check("and counts once the host says so", player.records.damage_dealt == dealt + 8.0 and counted.size() == 1, player.records.damage_dealt - dealt)
	var kills: int = player.records.monsters_killed
	stats.reward(hit, 8.0, true)
	stats.show_death(player)
	t.check("so does a kill", player.records.monsters_killed == kills + 1 and deaths.size() == 1 and stats.is_dead() and shown.is_down(), player.records.monsters_killed - kills)
	values[0] = 0.05
	shown.take_net_state(at + Vector3(1.0, 0.0, 0.0), Vector3(2.0, 0.0, 0.0), 1.5, 30.0, values)
	t.check("it is where, and how, the host says", shown.global_position.is_equal_approx(at + Vector3(1.0, 0.0, 0.0)) and stats.health == 30.0 and shown.windup_share() > 0.0 and shown.facing_yaw == 1.5, [shown.global_position - at, stats.health, shown.windup_share()])
	shown._hit_in = -1.0e-9
	var packed: StreamPeerBuffer = StreamPeerBuffer.new()
	var world: WorldLink = WorldLink.new()
	shown.told_id = 1
	world._put_state(packed, shown)
	packed.seek(0)
	var told: WorldLink.State = world._read_state(packed)
	t.check("a windup that is just over arrives as over", told != null and told.values[0] < 0.0 and told.id == 1 and told.health == 30.0, told)
	packed.data_array = packed.data_array.slice(0, 20)
	packed.seek(0)
	t.check("half a state is none", world._read_state(packed) == null, "")
	world.free()
	shown.told_id = 0
	shown.take_net_values(PackedFloat32Array([1.0]))
	var health: float = player.stats.health
	shown.take_moment(&"strike", ["x"])
	shown.take_moment(&"strike", [5])
	shown.take_moment(&"nothing", [])
	t.check("nonsense about it does nothing", player.stats.health == health, player.stats.health)
	shown._strike(player)
	t.check("its strike is taken here", player.stats.health < health, player.stats.health)
	player.records.hit_one.disconnect(player.records.hit_one.get_connections().back()["callable"] as Callable)
	shown.free()
	player.stats.reset()
	NetSession.current = null
	session.free()
	await t.step(2)


func _test_shown_shots() -> void:
	var dummy: Node3D = (load("res://scenes/maps/training_dummy.tscn") as PackedScene).instantiate() as Node3D
	dummy.position = player.global_position + Vector3(0.0, 0.0, -5.0)
	shell.add_child(dummy)
	await t.step(2)
	var hits: Array[float] = []
	Stats.find_in(dummy).damaged.connect(func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: hits.append(amount))
	var shot: ProjectileData = load("res://resources/projectiles/arrow.tres") as ProjectileData
	var from: Vector3 = player.global_position + Vector3.UP
	for is_copy: bool in [true, false]:
		var ended: Array[bool] = []
		var projectile: Projectile = Projectile.launch(shell, shot, from, from, Vector3.FORWARD, player, Hit.make(5.0, DamageType.Kind.PHYSICAL, from, player), is_copy)
		projectile.impacted.connect(func(_point: Vector3, _victims: Array[Node3D]) -> void: ended.append(true))
		await t.step(40)
		t.check("the copy of a friend's shot flies and hurts nobody" if is_copy else "a shot of one's own does", ended.size() == 1 and hits.size() == (0 if is_copy else 1), [ended.size(), hits])
	dummy.free()


## What an enemy always has is not forgotten for a status.
func _test_innate() -> void:
	var enemy: Enemy = (load("res://scenes/enemies/skeleton.tscn") as PackedScene).instantiate() as Enemy
	enemy.posted = true
	enemy.position = player.global_position + Vector3(0.0, 0.0, -8.0)
	shell.add_child(enemy)
	enemy.strengthen(1.0, 0.5)
	var stats: Stats = Stats.find_in(enemy)
	var factor: float = stats.dealt_factor(DamageType.Kind.PHYSICAL)
	var statuses: Statuses = Statuses.find_in(enemy)
	statuses.apply(load("res://resources/statuses/burning.tres") as StatusData)
	await t.step(2)
	t.check("an enemy grown for more players stays so with a status", factor > 1.4 and is_equal_approx(stats.dealt_factor(DamageType.Kind.PHYSICAL), factor), [factor, stats.dealt_factor(DamageType.Kind.PHYSICAL)])
	statuses.remove(&"burning")
	await t.step(2)
	t.check("and without it again", is_equal_approx(stats.dealt_factor(DamageType.Kind.PHYSICAL), factor), stats.dealt_factor(DamageType.Kind.PHYSICAL))
	enemy.free()


func _key(code: Key, letter: String = "") -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.unicode = letter.unicode_at(0) if not letter.is_empty() else 0
	return event


func _test_typing() -> void:
	var view: MenuView = MenuView.new()
	shell.add_child(view)
	var typed: Array[String] = ["a"]
	view.add_text("Name", 4, func() -> String: return typed[0], func(value: String) -> void: typed[0] = value)
	view.add_button("Other", func() -> void: typed[0] = "pressed")
	view.handle(_key(KEY_B, "b"))
	t.check("nothing is typed before the line is chosen", typed[0] == "a", typed[0])
	view._activate(view.entries[0])
	for letter: String in ["b", "C", "1", "2"]:
		view.handle(_key(KEY_B, letter))
	t.check("typing adds letters up to the limit", typed[0] == "abC1", typed[0])
	view.handle(_key(KEY_BACKSPACE))
	t.check("backspace takes one away, and moving keys belong to the line", typed[0] == "abC" and view.handle(_key(KEY_DOWN)) and view.selected == 0, typed[0])
	view.handle(_key(KEY_ESCAPE))
	t.check("Escape ends it", view.waiting == null and typed[0] == "abC", typed[0])
	view.queue_free()


func _test_menus() -> void:
	var start: StartMenu = shell.get_node("StartMenu") as StartMenu
	var labels: Callable = func(view: MenuView) -> Array: return view.entries.map(func(entry: MenuView.Entry) -> String: return entry.label)
	start.open()
	t.check("the title offers to join", labels.call(start._view)[1] == "Join", labels.call(start._view))
	start.open_join()
	t.check("with an address and a look around", labels.call(start._view).slice(0, 3) == ["Address", "Join this address", "Looking for games on this network"], labels.call(start._view))
	start._finder.hear(JSON.stringify({"game": "glably", "name": "Nia", "players": 2, "port": 24545}).to_utf8_buffer(), "192.168.0.9")
	t.check("a game found is listed", "Nia's game, 2 of 6" in labels.call(start._view), labels.call(start._view))
	start._view.waiting = start._view.entries[0]
	var cancel: InputEventAction = InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	start._view.waiting = null
	start._unhandled_input(cancel)
	t.check("Escape goes back to the title", start._finder == null and labels.call(start._view)[0] == "Play", labels.call(start._view))
	start.join("192.168.0.9")
	var slots: CharacterSlots = shell.get_slots()
	t.check("joining without a character asks for one first", slots.visible and start._bound_for == "192.168.0.9" and NetSession.current == null, start._bound_for)
	slots.visible = false
	start.open()
	t.check("and going back forgets it", start._bound_for.is_empty(), start._bound_for)
	start.visible = false
	ClassSelect.set_controls(player, null, true)
	var escape: EscapeMenu = shell.get_node("EscapeMenu") as EscapeMenu
	escape.open()
	t.check("the escape menu opens the game", labels.call(escape._view) == ["Resume", "Records", "Settings", "Open to friends", "Main menu", "Quit"], labels.call(escape._view))
	escape.close()
	var settings: SettingsPanel = SettingsPanel.new()
	shell.add_child(settings)
	t.check("the settings have a name", "Your name for friends" in labels.call(settings.view()), labels.call(settings.view()))
	settings.queue_free()
	GameSettings.player_name = "Nia"
	GameSettings.save("user://net_test_settings.cfg")
	GameSettings.player_name = "Other"
	GameSettings.load_and_apply(shell.get_tree(), "user://net_test_settings.cfg")
	t.check("and it is kept", GameSettings.player_name == "Nia", GameSettings.player_name)
	DirAccess.remove_absolute("user://net_test_settings.cfg")
	GameSettings.use_defaults(shell.get_tree())

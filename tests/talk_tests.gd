class_name TalkTests
extends RefCounted
## What friends say to each other, without a network: chat and its line, pings, emotes, and trades between two machines,
## whose messages are carried by hand here, late, cut off or at random. Real machines are tools/net_test.sh.

const MEETING: Vector3 = Vector3(-34.0, 0.05, 36.0)
const GOODS: Array[String] = ["dagger", "leaf_pin", "baggy_skin", "short_sword", "frying_pan", "dandelion"]


## Two machines in one: whatever is told to the mirror of somebody goes to that somebody, once [method carry] lets it.
class Wire extends Talk:
	## Mirror of a player -> the player, and the player -> their mirror.
	var plays: Dictionary[Player, Player] = {}
	var shown_as: Dictionary[Player, Player] = {}
	## For each player what is under way to them, each [kind, arguments].
	var under_way: Dictionary[Player, Array] = {}
	var told: Array[StringName] = []

	func connect_two(first: Player, shown_first: Player, second: Player, shown_second: Player) -> void:
		plays = {shown_first: first, shown_second: second}
		shown_as = {first: shown_first, second: shown_second}
		under_way = {first: [], second: []}

	func tell_trade(to: Player, kind: StringName, args: Array = []) -> void:
		told.append(kind)
		if plays.has(to):
			under_way[plays[to]].append([kind, bytes_to_var(var_to_bytes(args))])

	## Lets up to so many messages to a player arrive, in their order.
	func carry(to: Player, most: int = 100) -> void:
		for i: int in mini(most, under_way[to].size()):
			var message: Array = under_way[to].pop_front()
			var other: Player = under_way.keys().filter(func(player: Player) -> bool: return player != to)[0]
			to.trading.hear(shown_as[other], message[0] as StringName, message[1] as Array)


## Knows the four players of the two machines: the first has number 1 there, the second 2.
class TwoMachines extends NetSession:
	var ids: Dictionary[Player, int] = {}
	## What was sent to guests, each [who, method, arguments].
	var sent: Array[Array] = []

	func _send(to: int, method: StringName, args: Array, _on: Node) -> void:
		sent.append([to, method, args])

	func id_of(player: Player) -> int:
		return ids.get(player, 0)

	func player_of(id: int) -> Player:
		for player: Player in ids:
			if ids[player] == id:
				return player
		return null


var t: TestRunner
var items: ItemTests
var me: Player
var other: Player
var shell: GameShell
var session: TwoMachines
var wire: Wire
## Me as the other machine shows me, and the other one as mine does.
var shown_me: Player
var shown_other: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	me = t.player


func run() -> void:
	shell = me.get_parent() as GameShell
	t.use_config(TestRunner.neutral_config())
	items.clear()
	await t.place(MEETING)
	_open()
	_test_lines()
	await _test_typing()
	await _test_pings()
	await _test_ping_target()
	_test_emote_poses()
	await _test_emotes()
	await _test_wheel()
	await _test_friends_emote()
	await _test_watching()
	_close()
	await _test_trades()
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	items.clear()
	me.queue_class(&"assassin")
	await t.place(TestRunner.OPEN_GROUND)


## A game this machine hosts. Nothing is sent: there is nobody else.
func _open() -> void:
	session = TwoMachines.new()
	session.is_hosting = true
	session.world = WorldLink.new()
	session.world.session = session
	session.world._map = t.map
	session.add_child(session.world)
	wire = Wire.new()
	wire.session = session
	session.talk = wire
	t.add_child(wire)
	NetSession.current = session


func _close() -> void:
	NetSession.current = null
	wire.free()
	session.free()


## Lets somebody speak whose calls have the number 0, as calls without a network have.
func _add_guest(username: String) -> void:
	var guest: NetSession.Guest = NetSession.Guest.new()
	guest.username = username
	session.guests[0] = guest


# --- Chat ---

func _test_lines() -> void:
	var talk: Talk = wire
	t.check("alone nothing is said and nothing shown", _alone(func() -> bool: return Talk.current() == null and Talk.shown().is_empty()), "")
	var own_name: String = GameSettings.player_name
	GameSettings.player_name = "Nia"
	talk.say("  Hello 雪there ")
	t.check("a line is said with the own name and letters the font has", talk.lines.size() == 1 and talk.lines[0].who == "Nia" and talk.lines[0].text == "Hello there", talk.lines.map(func(line: Talk.Line) -> String: return line.text))
	talk.say("   ")
	talk.say("雪")
	t.check("nothing is not said", talk.lines.size() == 1, talk.lines.size())
	talk._take_line("from a stranger")
	t.check("nobody is heard who is not here", talk.lines.size() == 1, talk.lines.size())
	_add_guest("Ben")
	talk._take_line("x".repeat(500))
	t.check("a friend's line is cut", talk.lines.size() == 2 and talk.lines[1].who == "Ben" and talk.lines[1].text.length() == Talk.MAX_TEXT, talk.lines[1].text.length())
	var rows: PackedStringArray = ChatBox.rows_of(talk.lines[1])
	t.check("a word without end is broken into rows", rows.size() >= 2 and Array(rows).all(func(row: String) -> bool: return PixelFont.width_of(row) <= ChatBox.WIDTH), rows)
	for i: int in 20:
		talk._take_line("again")
	t.check("who says too much at once is not heard", talk.lines.size() == 1 + Talk.BURST, talk.lines.size())
	session.time += Talk.BURST_TIME + 0.1
	session.sent.clear()
	talk.say("and Nia")
	t.check("what is said is told to every guest", session.sent == [[0, &"_take_line", ["and Nia"]]], session.sent)
	talk._take_line("later")
	t.check("until a while has passed", talk.lines.back().text == "later", talk.lines.back().text)
	for i: int in 100:
		talk.note("Ben is here")
	t.check("only so many lines are kept, the newest", talk.lines.size() == Talk.MAX_LINES and talk.lines.back().who.is_empty(), talk.lines.size())
	session.time += Talk.BURST_TIME + 0.1
	for i: int in 20:
		talk.say("me too")
	t.check("the own ones have the same limit, and say so", talk.lines.filter(func(line: Talk.Line) -> bool: return line.text == "me too").size() == Talk.BURST and talk.lines.back().text == "Not so fast", talk.lines.back().text)
	session.sent.clear()
	talk._take_trade("swap", [1, 1])
	talk._take_trade("offer", [1, []])
	t.check("a swap asked of nobody here is refused, and nothing else answered", session.sent == [[0, &"_take_trade", ["no", [false]]]], session.sent)
	talk.lines.clear()
	GameSettings.player_name = own_name


func _alone(asked: Callable) -> bool:
	NetSession.current = null
	var answer: bool = asked.call()
	NetSession.current = session
	return answer


func _key(code: Key, letter: String = "") -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.unicode = letter.unicode_at(0) if not letter.is_empty() else 0
	return event


func _test_typing() -> void:
	var box: ChatBox = shell.get_node("ChatBox") as ChatBox
	session.time += Talk.BURST_TIME + 0.1
	# The devices of this machine, which a test has not.
	var devices: LocalInputSource = LocalInputSource.new()
	me.add_child(devices)
	me.input_source = devices
	t.check("the line is for friends, and not for menus", box.can_open() and not _alone(box.can_open) and not _in_menu(devices, box.can_open), "")
	Input.action_press(&"move_up")
	var walks: bool = not devices.sample(0).move.is_zero_approx()
	box._unhandled_input(_key(KEY_ENTER))
	t.check("Enter opens it, and the keys are its own", walks and box.is_typing and devices.sample(1).move.is_zero_approx(), [walks, box.is_typing])
	t.check("nothing else listens meanwhile: no ping, no wheel", not LocalInputSource.is_free(me) and not (shell.get_node("Hud/EmoteWheel") as EmoteWheel)._can_open(), "")
	Input.action_release(&"move_up")
	var before: int = wire.lines.size()
	for letter: String in ["h", "i", "!", "雪", "x"]:
		box.type(_key(KEY_H, letter))
	box.type(_key(KEY_BACKSPACE))
	t.check("letters come and go", box.text == "hi!", box.text)
	box.type(_key(KEY_ENTER))
	t.check("Enter says it and gives the keys back", not box.is_typing and not devices.is_typing and wire.lines.size() == before + 1 and wire.lines.back().text == "hi!", wire.lines.size())
	box.set_typing(true)
	box.type(_key(KEY_H, "h"))
	box.type(_key(KEY_ESCAPE))
	t.check("Escape says nothing", not box.is_typing and wire.lines.size() == before + 1 and box.text.is_empty(), wire.lines.size())
	box.set_typing(true)
	box.text = "hey"
	t.get_tree().root.push_input(_key(KEY_ENTER))
	t.check("the Enter that sends is the line's alone, or it would open it again", not box.is_typing and wire.lines.back().text == "hey", box.is_typing)
	box.text = "a".repeat(200)
	box.type(_key(KEY_B, "b"))
	t.check("a line has an end", box.text.length() == Talk.MAX_TEXT, box.text.length())
	box.text = ""
	var line: Talk.Line = wire.lines.back()
	var fresh: float = box.opacity_of(line)
	session.time += box.hold_time + box.fade_time * 0.5
	var fading: float = box.opacity_of(line)
	session.time += box.fade_time
	var gone: float = box.opacity_of(line)
	box.set_typing(true)
	t.check("lines fade, and all are seen while typing", fresh == 1.0 and absf(fading - 0.5) < 0.1 and gone == 0.0 and box.opacity_of(line) == 1.0, [fresh, fading, gone])
	NetSession.current = null
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check("without friends the line closes by itself", not box.is_typing and not devices.is_typing, box.is_typing)
	NetSession.current = session
	me.input_source = t.input
	devices.free()
	await t.step(1)


func _in_menu(devices: LocalInputSource, asked: Callable) -> bool:
	devices.actions_enabled = false
	var answer: bool = asked.call()
	devices.actions_enabled = true
	return answer


# --- Pings ---

func _test_pings() -> void:
	var talk: Talk = wire
	var marks: PingMarks = shell.get_node("PingMarks") as PingMarks
	session.time += Talk.BURST_TIME + 0.1
	_add_guest("Ben")
	talk._take_ping(Vector3(NAN, 0.0, 0.0), "")
	talk._take_ping(Vector3(1.0e9, 0.0, 0.0), "")
	t.check("no ping at nonsense", talk.pings.is_empty(), talk.pings.size())
	talk._take_ping(me.global_position + Vector3(3.0, 0.0, 0.0), "no/such/thing")
	t.check("a spot is shown with the name", talk.pings.size() == 1 and talk.pings[0].who == "Ben" and talk.pings[0].target == null, talk.pings.size())
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check("by a plate on the screen", marks._panels.size() == 1 and marks._panels[0].active and marks._panels[0].on_screen, marks._panels.size())
	var lying: WorldItem = WorldItem.put(shell, ItemInstance.create(ItemTests.load_item("dagger"), ItemQuality.all()[5]), me.global_position + Vector3(0.0, 0.0, -5.0))
	session.world.items[5] = lying
	talk._take_ping(Vector3.ZERO, "i:5")
	var mark: PingMark = PingMark.new()
	mark.ping = talk.pings[0]
	t.check("one's next ping takes the place of the last", talk.pings.size() == 1 and talk.pings[0].target == lying and talk.pings[0].place().distance_to(lying.global_position) < 0.01, talk.pings.size())
	t.check("an item is named", mark.label() == lying.item.title() and mark.content_size().y > 10.0, mark.label())
	lying.take()
	t.check("and gone once someone takes it", talk.pings[0].is_over(session.time), "")
	mark.free()
	await t.step(2)
	t.check("from the screen too", talk.pings.is_empty() and not marks._panels[0].active, talk.pings.size())
	session.world.items.clear()
	talk._take_ping(Vector3.ONE, "")
	session.time += Talk.PING_TIME - 0.1
	await t.step(2)
	var still: bool = talk.pings.size() == 1
	session.time += 0.2
	await t.step(2)
	t.check("a ping lasts five seconds", still and talk.pings.is_empty(), [still, talk.pings.size()])
	talk._take_ping(Vector3.ONE, ".")
	t.check("only items and enemies are followed", talk.pings[0].target == null, talk.pings[0].target)
	for i: int in 20:
		talk._take_ping(Vector3(i, 0.0, 0.0), "")
	t.check("not too many at once", talk.pings[0].spot.x < Talk.BURST, talk.pings[0].spot)
	talk.pings.clear()


func _test_ping_target() -> void:
	var marks: PingMarks = shell.get_node("PingMarks") as PingMarks
	session.time += Talk.BURST_TIME + 0.1
	var enemy: Enemy = (load("res://scenes/enemies/skeleton.tscn") as PackedScene).instantiate() as Enemy
	enemy.position = me.global_position + Vector3(6.0, 0.0, 0.0)
	enemy.posted = true
	shell.add_child(enemy)
	var lying: WorldItem = WorldItem.put(shell, ItemInstance.create(ItemTests.load_item("dagger")), me.global_position + Vector3(0.0, 0.0, -6.0))
	await t.step(3)
	_look_at(marks, lying.global_position + Vector3(0.3, 0.6, 0.0))
	marks.point()
	t.check("which is told to the guests by its number", session.sent.back() == [0, &"_take_ping", [lying.global_position, "i:0"]], session.sent.back())
	t.check("a ping near an item shows the item", wire.pings.size() == 1 and wire.pings.values()[0].target == lying, wire.pings.values().map(func(ping: Talk.Ping) -> Variant: return ping.target))
	_look_at(marks, enemy.global_position + Vector3(0.0, 0.8, 0.0))
	marks.point()
	t.check("on an enemy the enemy", wire.pings.values()[0].target == enemy, wire.pings.values()[0].target)
	_look_at(marks, me.global_position + Vector3(-3.0, 0.0, 3.0))
	marks.point()
	t.check("else the spot", wire.pings.values()[0].target == null and absf(wire.pings.values()[0].spot.y - me.global_position.y) < 0.3, wire.pings.values()[0].spot)
	_look_at(marks, enemy.global_position + Vector3(0.0, 0.6, 0.55))
	marks.point()
	var beside: Variant = wire.pings.values()[0].target
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	marks.point()
	t.check("just beside an enemy the enemy, but not a sleeper nobody is told of", beside == enemy and wire.pings.values()[0].target == null, [beside, wire.pings.values()[0].target])
	enemy.process_mode = Node.PROCESS_MODE_INHERIT
	session.time += Talk.BURST_TIME + 0.1
	var spot: Vector3 = wire.pings.values()[0].spot
	_look_at(marks, marks.camera.global_position + Vector3.UP * 10.0 + Vector3.RIGHT * 0.1)
	t.check("the sky is no place", not marks.point() and wire.pings.values()[0].spot == spot, "")
	_look_at(marks, enemy.global_position + Vector3(0.0, 0.8, 0.0))
	marks.point()
	Stats.find_in(enemy).take_damage(1.0e5)
	await t.step(2)
	t.check("a fallen enemy is shown no longer", wire.pings.is_empty(), wire.pings.size())
	enemy.free()
	lying.take()
	await t.step(2)


## The view stands over the player and looks at a point.
func _look_at(marks: PingMarks, point: Vector3) -> void:
	marks.camera.global_position = me.global_position + Vector3(0.0, 2.0, 0.0)
	marks.camera.look_at(point)


# --- Emotes ---

func _test_emote_poses() -> void:
	var wrong: Array[String] = []
	for kind: Emote.Kind in Emote.NAMES:
		var length: float = Emote.LENGTHS[kind]
		var most: float = 0.0
		for i: int in 200:
			var pose: Emote = Emote.at(kind, length * i / 200.0, i % 2 == 0)
			most = maxf(most, maxf(pose.lift, maxf(pose.lean.length(), absf(pose.stretch - 1.0))))
			if pose.lift < 0.0 or pose.stretch < 0.6 or pose.stretch > 1.3 or pose.hands.size() != 2 or not pose.hands[0].is_finite():
				wrong.append(Emote.NAMES[kind])
		for end: float in [0.0, length - 0.0001, length, -1.0, 100.0]:
			var pose: Emote = Emote.at(kind, end)
			if pose.lift > 0.01 or absf(pose.stretch - 1.0) > 0.01 or pose.lean.length() > 0.01 or pose.hands[0].length() > 0.01 or absf(wrapf(pose.turn, -PI, PI)) > 0.01:
				wrong.append("%s at %.2f" % [Emote.NAMES[kind], end])
		if most < 0.1:
			wrong.append("%s does nothing" % Emote.NAMES[kind])
	t.check("every emote begins and ends at rest", wrong.is_empty(), wrong)
	t.check("a wave is of one hand", Emote.at(Emote.Kind.WAVE, 0.9).hands[0].y > 0.5 and Emote.at(Emote.Kind.WAVE, 0.9).hands[1] == Vector3.ZERO
		and Emote.at(Emote.Kind.WAVE, 0.9, true).hands[1].y > 0.5 and Emote.at(Emote.Kind.WAVE, 0.9, true).hands[0] == Vector3.ZERO, "")


func _test_emotes() -> void:
	var visual: BlobVisual = me.get_node("BlobVisual") as BlobVisual
	var hand: FloatingHand = me.get_node("HandRight") as FloatingHand
	var at: Vector3 = me.global_position
	var rest: float = hand.global_position.y - at.y
	me.emoted.emit(Emote.Kind.WAVE)
	await t.step(40)
	t.check("a wave lifts the hand", visual.is_emoting() and hand.global_position.y - at.y > rest + 0.4, [rest, hand.global_position.y - at.y])
	await t.step(90)
	t.check("and is over by itself", not visual.is_emoting() and absf(hand.global_position.y - at.y - rest) < 0.25, hand.global_position.y - at.y)
	me.emoted.emit(Emote.Kind.HOP)
	var highest: float = 0.0
	var changes: int = 0
	var last: float = visual.global_position.y
	var moved: float = 0.0
	for i: int in 60:
		await t.step(1)
		highest = maxf(highest, visual.global_position.y - at.y)
		moved = maxf(moved, me.global_position.distance_to(at))
		changes += 1 if absf(visual.global_position.y - last) > 0.001 else 0
		last = visual.global_position.y
	t.check("a hop lifts the body, not the player", highest > 0.4 and moved < 0.01, [highest, moved])
	t.check("at twelve poses a second", changes >= 6 and changes <= 13, changes)
	me.emoted.emit(Emote.Kind.DANCE)
	await t.step(20)
	var danced: bool = visual.is_emoting()
	t.input.attack = true
	await t.step(3)
	t.input.release_all()
	await t.step(10)
	t.check("an attack ends a dance", danced and not visual.is_emoting() and absf(visual.global_position.y - me.global_position.y) < 0.02, visual.global_position.y - at.y)
	await t.step(40)
	me.emoted.emit(Emote.Kind.SAD)
	await t.step(20)
	var height: float = visual.current_height()
	t.input.jump = true
	await t.step(8)
	t.input.release_all()
	t.check("being sad is low, and a jump ends it", height < 0.85 and not visual.is_emoting(), height)
	await t.step(60)
	items.wear("greatsword", Equipment.Slot.WEAPON_RIGHT)
	await t.step(30)
	var left: FloatingHand = me.get_node("HandLeft") as FloatingHand
	var held_at: float = left.global_position.y
	me.emoted.emit(Emote.Kind.WAVE)
	await t.step(40)
	t.check("with a weapon in the right the left hand waves, off a two-handed one too", left.global_position.y > held_at + 0.2 and left.global_position.y - me.global_position.y > 1.0, [held_at, left.global_position.y])
	items.clear()
	await t.step(90)


func _test_wheel() -> void:
	var wheel: EmoteWheel = shell.get_node("Hud/EmoteWheel") as EmoteWheel
	var camera: FollowCamera = shell.get_node("FollowCamera") as FollowCamera
	var kinds: Array[int] = []
	var listen: Callable = func(kind: Emote.Kind) -> void: kinds.append(kind)
	me.emoted.connect(listen)
	for way: Vector2 in [Vector2(3.0, -50.0), Vector2(60.0, 5.0), Vector2(-4.0, 70.0), Vector2(-40.0, 0.0), Vector2(4.0, 4.0)]:
		wheel._unhandled_input(_action(&"emote", true))
		wheel.move(way)
		wheel._unhandled_input(_action(&"emote", false))
	t.check("up, right, down and left are the four emotes, the middle none", kinds == [Emote.Kind.WAVE, Emote.Kind.HOP, Emote.Kind.SAD, Emote.Kind.DANCE], kinds)
	wheel._unhandled_input(_action(&"emote", false))
	t.check("letting go without opening does nothing", kinds.size() == 4, kinds.size())
	wheel._unhandled_input(_action(&"emote", true))
	var yaw: float = camera.yaw
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.screen_relative = Vector2(60.0, 0.0)
	wheel._input(motion)
	t.check("the mouse chooses meanwhile", wheel.is_open and wheel.chosen() == 1 and camera.yaw == yaw, wheel.chosen())
	me.stats.take_damage(1.0e5)
	await t.step(3)
	t.check("who goes down has no wheel", not wheel.is_open, "")
	wheel._unhandled_input(_action(&"emote", true))
	t.check("nor gets one", not wheel.is_open, "")
	me.emoted.disconnect(listen)
	await t.place(MEETING)


func _action(action: StringName, pressed: bool) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	return event


func _test_friends_emote() -> void:
	var net: NetTests = NetTests.new(t)
	net.shell = shell
	NetSession.current = null
	var line: NetTests.Wire = net._wire(0.1)
	var visual: BlobVisual = line.mirror.player.get_node("BlobVisual") as BlobVisual
	await net._pass(line, 10)
	me.emoted.emit(Emote.Kind.DANCE)
	await net._pass(line, 30)
	t.check("a friend's dance is seen", visual.is_emoting() and visual._emote == Emote.Kind.DANCE, visual._emote)
	await net._pass(line, 240)
	var kinds: Array[int] = []
	line.mirror.player.emoted.connect(func(kind: Emote.Kind) -> void: kinds.append(kind))
	for args: Array in [[], [99], [-1], ["wave"], [1.0], [0, 0]]:
		line.mirror.hear(line.time, &"emoted", args)
	await net._pass(line, 20)
	t.check("an emote nobody knows is none", kinds.is_empty() and not visual.is_emoting(), kinds)
	net._cut(line)
	NetSession.current = session
	await t.step(1)


## After the end, friends are watched; one of them leaves the game.
func _test_watching() -> void:
	var over: GameOverScreen = shell.get_node("GameOver") as GameOverScreen
	var camera: FollowCamera = shell.get_node("FollowCamera") as FollowCamera
	var map: MapDisplay = shell.get_node("MapDisplay") as MapDisplay
	var friends: Array[Player] = []
	for i: int in 2:
		var body: Player = _show(me)
		var guest: NetSession.Guest = NetSession.Guest.new()
		guest.id = 10 + i
		guest.mirror = body.mirror
		session.guests[guest.id] = guest
		friends.append(body)
	t.check("a friend is watched, by the camera and the map", over.watch_next() and over.is_watching and is_same(over.watched, friends[0]) and camera.target == friends[0] and map.player == friends[0], over.watched)
	friends[0].free()
	t.check("one who leaves the game hands the view on at once", over.is_watching and is_same(over.watched, friends[1]) and camera.target == friends[1] and map.player == friends[1], over.watched)
	friends[1].free()
	t.check("the last one back to the own remains", not over.is_watching and camera.target == me and map.player == me, camera.target)
	session.guests.erase(10)
	session.guests.erase(11)
	ClassSelect.set_controls(me, null, true)
	await t.step(1)


# --- Trades between machines ---

func _test_trades() -> void:
	other = t.map.get_node("TestPlayer") as Player
	var auto: AutoTrader = other.get_node("AutoTrader") as AutoTrader
	auto.set_physics_process(false)
	var goods: Array[ItemInstance] = other.inventory.bag.items()
	_open()
	me.global_position = other.global_position + Vector3(1.5, 0.0, 0.0)
	await t.step(3)
	_show_both()
	await _test_asking()
	await _test_swap()
	await _test_changes()
	await _test_no_room()
	await _test_left_before()
	await _test_cut_off()
	await _test_held()
	await _test_trade_nonsense()
	await _test_random()
	me.trading.cancel()
	other.trading.cancel()
	await _settle()
	_close()
	shown_me.free()
	shown_other.free()
	(shell.get_node("InventoryScreen") as InventoryScreen).set_open(false)
	_fill(other, [])
	for item: ItemInstance in goods:
		other.inventory.pick_up(item)
	auto.set_physics_process(true)
	await t.step(30)


func _show_both() -> void:
	shown_me = _show(me)
	shown_other = _show(other)
	session.ids = {me: 1, shown_me: 1, other: 2, shown_other: 2}
	wire.connect_two(me, shown_me, other, shown_other)


func _show(player: Player) -> Player:
	var body: Player = (load(NetSession.MIRROR_SCENE) as PackedScene).instantiate() as Player
	body.username = player.username
	body.position = player.global_position
	shell.add_child(body)
	return body


## Lets everything arrive, and the answers to it.
func _settle() -> void:
	for i: int in 8:
		wire.carry(me)
		wire.carry(other)
		await t.step(1)


func _fill(player: Player, ids: Array) -> void:
	for item: ItemInstance in player.inventory.bag.items():
		player.inventory.bag.remove(item)
	for id: String in ids:
		player.inventory.bag.add(ItemInstance.create(ItemTests.load_item(id), ItemQuality.all()[ids.size()]))


func _has(player: Player) -> Array[String]:
	var ids: Array[String] = []
	for item: ItemInstance in player.inventory.bag.items():
		ids.append("%s %d %d" % [item.data.id, item.quality.rank, item.count])
	ids.sort()
	return ids


## Both stand in one trade with these bags: tier 2 for the own, 3 for theirs, after how many they are.
func _begin(my_items: Array = ["dagger", "leaf_pin"], their_items: Array = ["dandelion", "baggy_skin", "short_sword"]) -> void:
	me.trading.cancel()
	other.trading.cancel()
	await _settle()
	_fill(me, my_items)
	_fill(other, their_items)
	me.trading.ask(shown_other)
	await _settle()
	other.trading.ask(shown_me)
	await _settle()


func _offer(player: Player, index: int) -> void:
	player.queue_trade(TradeCommand.offer(player.inventory.bag.items()[index]))


func _accept(player: Player) -> void:
	player.trading.session.lock_left = 0.0
	player.queue_trade(TradeCommand.accept(player.trading.session.revision))


func _test_asking() -> void:
	var notices: Array[String] = []
	var listen: Callable = func(text: String) -> void: notices.append(text)
	me.inventory.message.connect(listen)
	me.trading.ask(shown_other)
	me.trading.ask(shown_other)
	await _settle()
	t.check("a friend on another machine is asked, once", other.trading.asked_by == shown_me and other.trading.session == null and wire.told == [&"ask"], wire.told)
	var prompt: PlayerPrompt = PlayerPrompt.new()
	prompt.player = other
	prompt.other = shown_me
	t.check("and can accept", prompt.entries().get(InputActions.TRADE) == "Accept trade", prompt.entries())
	prompt.free()
	other.trading.ask(shown_me)
	await _settle()
	t.check("then both are in a trade, each in its own", me.trading.session is RemoteTrade and other.trading.session is RemoteTrade and me.trading.session != other.trading.session
		and me.trading.session.sides == [me, shown_other] and other.trading.session.sides == [other, shown_me], [me.trading.session, other.trading.session])
	var third: Player = _show(other)
	session.ids[third] = 3
	wire.told.clear()
	me.trading.hear(third, &"ask", [])
	me.trading.hear(third, &"begin", [])
	me.trading.hear(third, &"swap", [1, 1])
	me.trading.hear(third, &"end", [])
	await t.step(2)
	t.check("a third one is told that it is busy, and cannot begin, swap or end", wire.told == [&"busy", &"end", &"no"] and me.trading.session != null and me.trading.session.sides[1] == shown_other and me.trading.asked_by == null, wire.told)
	# As if they had traded before.
	third.tree_exiting.connect(me.trading._on_friend_leaves.bind(third))
	third.free()
	t.check("and when it leaves, the trade goes on", me.trading.session != null and not me.trading.session.is_over, "")
	me.queue_trade(TradeCommand.cancel())
	await t.step(1)
	await _settle()
	t.check("one cancels for both", me.trading.session == null and other.trading.session == null and "Trade ended" in notices, notices)
	me.trading.ask(shown_other)
	other.trading.ask(shown_me)
	await _settle()
	t.check("asking each other at the same time begins it too", me.trading.session != null and other.trading.session != null, "")
	me.queue_trade(TradeCommand.cancel())
	other.queue_trade(TradeCommand.cancel())
	await t.step(1)
	await _settle()
	t.check("cancelling at the same time as well", me.trading.session == null and other.trading.session == null, "")
	wire.told.clear()
	me.trading.hear(shown_other, &"begin", [])
	await t.step(2)
	t.check("nobody begins a trade nobody asked for", me.trading.session == null and wire.told == [&"end"], wire.told)
	await _settle()
	me.trading.ask(shown_other)
	await _settle()
	await t.step(roundi(other.trading.question_time * 60.0) + 5)
	t.check("a question is forgotten after a while", other.trading.asked_by == null, "")
	other.stats.take_damage(1.0e6)
	await t.step(roundi(me.trading.answer_time * 60.0) + 5)
	notices.clear()
	me.trading.ask(shown_other)
	await _settle()
	t.check("who is down does not trade", other.is_downed() and other.trading.asked_by == null and "%s cannot trade now" % shown_other.username in notices, notices)
	var stood: Vector3 = shown_other.global_position
	other.queue_respawn()
	await t.step(3)
	other.global_position = stood
	me.inventory.message.disconnect(listen)


func _test_swap() -> void:
	await _begin()
	_offer(me, 0)
	await _settle()
	_offer(other, 1)
	_offer(other, 2)
	await t.step(1)
	await _settle()
	var mine: TradeSession = me.trading.session
	var theirs: TradeSession = other.trading.session
	var shown: Array = mine.offers[1].items().map(func(item: ItemInstance) -> String: return String(item.data.id))
	t.check("both see both offers, at the same cells", shown == ["baggy_skin", "short_sword"] and CharacterSave.grid_list(mine.offers[1]) == CharacterSave.grid_list(theirs.offers[0])
		and CharacterSave.grid_list(theirs.offers[1]) == CharacterSave.grid_list(mine.offers[0]) and theirs.offers[1].items().size() == 1, shown)
	t.check("nobody accepts at once what is new", mine.lock_left > 0.0 and theirs.lock_left > 0.0 and not mine.can_accept(), mine.lock_left)
	var kept: Vector2i = me.inventory.bag.cell_of(me.inventory.bag.items()[1])
	_accept(me)
	await _settle()
	t.check("one acceptance is seen and changes nothing", theirs.accepted == [false, true] and mine.accepted == [true, false] and _has(me).size() == 2, [mine.accepted, theirs.accepted])
	_accept(other)
	await _settle()
	t.check("with both everything changes hands", _has(me) == ["baggy_skin 3 1", "leaf_pin 2 1", "short_sword 3 1"] and _has(other) == ["dagger 2 1", "dandelion 3 1"], [_has(me), _has(other)])
	t.check("the rest stays where it was", me.inventory.bag.items().any(func(item: ItemInstance) -> bool: return item.data.id == &"leaf_pin" and me.inventory.bag.cell_of(item) == kept), kept)
	t.check("and both are done", me.trading.session == null and other.trading.session == null and mine.is_over and theirs.is_over, "")
	await _begin()
	_offer(other, 0)
	await _settle()
	_accept(other)
	_accept(me)
	await _settle()
	t.check("gifts are possible", _has(me).size() == 3 and _has(other).size() == 2, [_has(me), _has(other)])
	await _begin()
	var skin: ItemInstance = ItemInstance.create(ItemTests.load_item("baggy_skin"), ItemQuality.all()[9])
	skin.pattern = 321
	me.inventory.pick_up(skin)
	me.queue_trade(TradeCommand.offer(skin))
	await _settle()
	_accept(me)
	_accept(other)
	await _settle()
	t.check("patterns and tiers go along", other.inventory.bag.items().any(func(item: ItemInstance) -> bool: return item.looks_like(skin) and item.quality == skin.quality and item.pattern == 321), _has(other))


func _test_changes() -> void:
	await _begin()
	_offer(me, 0)
	await _settle()
	_accept(other)
	_offer(me, 1)
	await t.step(1)
	# Their acceptance and the new offer pass each other.
	await _settle()
	t.check("an acceptance of an offer that has changed counts for nothing", me.trading.session.accepted == [false, false] and other.trading.session.accepted == [false, false]
		and other.trading.session.offers[1].items().size() == 2, [me.trading.session.accepted, other.trading.session.accepted])
	_accept(me)
	_accept(other)
	await t.step(2)
	wire.carry(me)
	await t.step(2)
	t.check("the machine with the lower number begins the swap", (me.trading.session as RemoteTrade).is_waiting and _has(me).is_empty() and &"swap" in wire.told, _has(me))
	t.check("what it holds is saved with the character", CharacterSave.from_dict(CharacterSave.dict_of(me)).bag.size() == 2, "")
	other.queue_trade(TradeCommand.reconsider())
	await t.step(1)
	await _settle()
	t.check("whoever thinks again in time is heard", _has(me) == ["dagger 2 1", "leaf_pin 2 1"] and _has(other).size() == 3 and me.trading.session.accepted == [false, false] and other.trading.session.accepted == [false, false], [_has(me), me.trading.session.accepted])
	_accept(me)
	_accept(other)
	await t.step(2)
	wire.carry(me)
	await t.step(2)
	_offer(other, 0)
	await t.step(2)
	await _settle()
	t.check("so is whoever changes the offer, and both still see the same", _has(me).size() == 2 and me.trading.session.offers[1].items().size() == 1
		and CharacterSave.grid_list(me.trading.session.offers[1]) == CharacterSave.grid_list(other.trading.session.offers[0]), me.trading.session.offers[1].items().size())
	other.inventory.bag.remove(other.trading.session.offers[0].items()[0])
	await t.step(2)
	await _settle()
	t.check("what leaves the bag leaves the offer on both machines", other.trading.session.offers[0].items().is_empty() and me.trading.session.offers[1].items().is_empty(), "")
	_offer(other, 0)
	await t.step(1)
	await _settle()
	me.queue_trade(TradeCommand.accept(me.trading.session.revision))
	await _settle()
	t.check("nothing is accepted in the first second", me.trading.session.offers[1].items().size() == 1 and me.trading.session.accepted == [false, false], me.trading.session.accepted)
	shown_other.global_position += Vector3(10.0, 0.0, 0.0)
	await _settle()
	t.check("walking away ends it for both", me.trading.session == null and other.trading.session == null, "")
	shown_other.global_position -= Vector3(10.0, 0.0, 0.0)


func _test_no_room() -> void:
	var notices: Array[String] = []
	var listen: Callable = func(text: String) -> void: notices.append(text)
	for full: Player in [me, other]:
		full.inventory.message.connect(listen)
		await _begin()
		while full.inventory.bag.add(ItemInstance.create(ItemTests.load_item("leaf_pin"))):
			pass
		var before: Array = [_has(me), _has(other)]
		_offer(other if full == me else me, 0)
		await t.step(1)
		await _settle()
		_accept(me)
		_accept(other)
		await _settle()
		t.check("without room nothing changes hands, whoever begins", [_has(me), _has(other)] == before and "No room for this trade" in notices and me.trading.session != null
			and me.trading.session.accepted == [false, false] and other.trading.session.accepted == [false, false], notices)
		notices.clear()
		full.inventory.message.disconnect(listen)


## An offered item leaves the bag just before the question comes.
func _test_left_before() -> void:
	var notices: Array[String] = []
	var listen: Callable = func(text: String) -> void: notices.append(text)
	other.inventory.message.connect(listen)
	await _begin()
	_offer(me, 0)
	_offer(other, 0)
	await t.step(1)
	await _settle()
	var before: Array[String] = _has(me)
	_accept(me)
	_accept(other)
	await t.step(2)
	wire.carry(me)
	await t.step(2)
	other.inventory.bag.remove(other.trading.session.offers[0].items()[0])
	wire.carry(other)
	await t.step(1)
	await _settle()
	t.check("an item gone just before the question: no swap, and no word of room", _has(me) == before and _has(other).size() == 2 and not "No room for this trade" in notices
		and me.trading.session != null and me.trading.held().is_empty(), [_has(me), notices])
	other.inventory.message.disconnect(listen)


## The friend is gone at any moment of a swap: each bag is as before or as after.
func _test_cut_off() -> void:
	var ends: Array[Array] = []
	for messages: int in 4:
		await _begin()
		_offer(me, 0)
		_offer(other, 0)
		await t.step(1)
		await _settle()
		var before: Array[String] = _has(me)
		var theirs_before: Array[String] = _has(other)
		_accept(me)
		_accept(other)
		await t.step(2)
		# Their acceptance, the question, the answer.
		for i: int in messages:
			wire.carry(other if i == 1 else me)
			await t.step(2)
		# As when the connection breaks: both see the other one go.
		wire.connect_two(me, null, other, null)
		shown_me.free()
		shown_other.free()
		await t.step(2)
		var after: Array[String] = ["dandelion 3 1", "leaf_pin 2 1"]
		var theirs_after: Array[String] = ["baggy_skin 3 1", "dagger 2 1", "short_sword 3 1"]
		t.check("cut off after %d messages, each bag is as before or as after" % messages, (_has(me) == before or _has(me) == after) and (_has(other) == theirs_before or _has(other) == theirs_after)
			and me.trading.session == null and other.trading.session == null and me.trading.held().is_empty(), [_has(me), _has(other)])
		ends.append([_has(me) == after, _has(other) == theirs_after])
		_show_both()
	t.check("which of the two depends on how far it came", ends == [[false, false], [false, false], [false, true], [true, true]], ends)


## While its items are out of the bag.
func _test_held() -> void:
	await _begin()
	_offer(me, 0)
	_offer(other, 0)
	await t.step(1)
	await _settle()
	_accept(me)
	_accept(other)
	await t.step(2)
	wire.carry(me)
	await t.step(2)
	me.queue_trade(TradeCommand.cancel())
	me.stats.take_damage(1.0e6)
	await t.step(3)
	t.check("neither cancelling nor going down ends it before the answer", me.is_downed() and me.trading.session != null and me.trading.held().size() == 1, me.trading.held())
	# Other things came into the bag meanwhile.
	while me.inventory.bag.add(ItemInstance.create(ItemTests.load_item("leaf_pin"))):
		pass
	var lying: int = t.get_tree().get_node_count_in_group(WorldItem.GROUP)
	await _settle()
	t.check("the answer comes also to who is down, and what finds no room falls to the feet", me.trading.session == null and t.get_tree().get_node_count_in_group(WorldItem.GROUP) == lying + 1 and "dagger 2 1" in _has(other), _has(other))
	var stood: Vector3 = shown_me.global_position
	_fill(me, [])
	await t.place(stood)
	items.clear()
	await _begin()
	_offer(me, 1)
	await _settle()
	var cell: Vector2i = me.inventory.bag.cell_of(me.inventory.bag.items()[1])
	_accept(me)
	_accept(other)
	await t.step(2)
	wire.carry(me)
	await t.step(2)
	var was_out: bool = me.inventory.bag.item_at(cell) == null
	other.trading.cancel()
	await _settle()
	t.check("what comes back is where it was", was_out and me.inventory.bag.item_at(cell) != null and me.inventory.bag.item_at(cell).data.id == &"leaf_pin" and _has(me).size() == 2 and me.trading.session == null, _has(me))


func _test_trade_nonsense() -> void:
	await _begin()
	var before: Array = [_has(me), _has(other)]
	_offer(me, 0)
	await _settle()
	for message: Array in [[&"accept", []], [&"accept", ["a", {}]], [&"accept", [99, 99]], [&"offer", ["x"]], [&"offer", [1]], [&"no", []], [&"done", []], [&"done", [4]], [&"swap", []], [&"swap", [1, 1]], [&"what", [1, 2]], [&"reconsider", [null]]]:
		me.trading.hear(shown_other, message[0] as StringName, message[1] as Array)
		other.trading.hear(shown_me, message[0] as StringName, message[1] as Array)
	await t.step(2)
	await _settle()
	t.check("nonsense moves no item", [_has(me), _has(other)] == before and me.trading.session != null and not me.trading.session.accepted.has(true), [_has(me), _has(other)])
	_accept(me)
	await t.step(1)
	var mine: RemoteTrade = me.trading.session as RemoteTrade
	me.trading.hear(shown_other, &"swap", [mine._their_count, mine._own_count])
	await t.step(2)
	t.check("the one who begins swaps is not asked to swap", _has(me) == before[0] and mine.accepted[0] and not mine.is_waiting, _has(me))
	for offer: Array in [[7], [{"item": {"id": "../x"}, "cell": [0, 0]}]]:
		me.trading.hear(shown_other, &"offer", [5, offer])
	await t.step(2)
	t.check("what is no item is not offered", me.trading.session != null and me.trading.session.offers[1].items().is_empty(), "")
	var dagger: Dictionary = {"item": CharacterSave.item_dict(ItemInstance.create(ItemTests.load_item("dagger"))), "cell": [0, 0]}
	me.trading.hear(shown_other, &"offer", [6, [dagger, dagger]])
	await t.step(2)
	t.check("two items in one place end the trade", me.trading.session == null and _has(me) == before[0], _has(me))
	for i: int in 500:
		me.trading.hear(shown_other, &"ask", [])
	t.check("no more than a few messages a tick", me.trading._heard.size() == Trading.MAX_HEARD, me.trading._heard.size())
	await _settle()


## Two machines do anything in any order, with messages that take any time: in the end everything is there once, and
## both see the same.
func _test_random() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	var wrong: Array = []
	var swaps: Array[int] = [0]
	var listen: Callable = func(text: String) -> void: swaps[0] += 1 if text == "Traded" else 0
	me.inventory.message.connect(listen)
	for seed_value: int in 24:
		random.seed = seed_value
		await _begin(GOODS.slice(0, 4), GOODS.slice(2, 6))
		var all: Array = _has(me) + _has(other)
		all.sort()
		for i: int in 90:
			_do_anything(me if random.randf() < 0.5 else other, random)
			wire.carry(me, random.randi_range(0, 2))
			wire.carry(other, random.randi_range(0, 2))
			await t.step(1)
		await _settle()
		await _settle()
		var left: Array = _has(me) + _has(other)
		left.sort()
		if left != all or not me.trading.held().is_empty() or not other.trading.held().is_empty():
			wrong.append([seed_value, "items", left])
		if (me.trading.session == null) != (other.trading.session == null):
			wrong.append([seed_value, "one still trades"])
		elif me.trading.session != null:
			var mine: TradeSession = me.trading.session
			var theirs: TradeSession = other.trading.session
			if CharacterSave.grid_list(mine.offers[1]) != CharacterSave.grid_list(theirs.offers[0]) or CharacterSave.grid_list(theirs.offers[1]) != CharacterSave.grid_list(mine.offers[0]):
				wrong.append([seed_value, "offers"])
			if mine.accepted != [theirs.accepted[1], theirs.accepted[0]]:
				wrong.append([seed_value, "acceptance", mine.accepted, theirs.accepted])
	me.inventory.message.disconnect(listen)
	t.check("whatever two machines do, everything is there once and both see the same", wrong.is_empty(), wrong)
	t.check("and many trades came about (%d)" % swaps[0], swaps[0] >= 15, swaps[0])


func _do_anything(player: Player, random: RandomNumberGenerator) -> void:
	var trade: TradeSession = player.trading.session
	if trade == null:
		player.trading.ask(shown_other if player == me else shown_me)
		return
	trade.lock_left = 0.0
	var own: Array[ItemInstance] = player.inventory.bag.items()
	var offered: Array[ItemInstance] = trade.offers[0].items()
	var what: float = random.randf()
	if what < 0.25 and not own.is_empty():
		player.queue_trade(TradeCommand.offer(own[random.randi_range(0, own.size() - 1)]))
	elif what < 0.32 and not offered.is_empty():
		player.queue_trade(TradeCommand.take_back(offered[random.randi_range(0, offered.size() - 1)]))
	elif what < 0.85:
		player.queue_trade(TradeCommand.accept(trade.revision))
	elif what < 0.93:
		player.queue_trade(TradeCommand.reconsider())
	elif what < 0.95:
		player.queue_trade(TradeCommand.cancel())

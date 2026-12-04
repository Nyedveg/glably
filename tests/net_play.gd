class_name NetPlay
extends SceneTree
## One machine of a game with friends, played by a script: tools/net_test.sh starts several on this one
## and adds up what they find wrong. Headless and in real time, with messages that come late and motions
## that get lost.
##
## godot --headless --path . --script res://tests/net_play.gd -- role port
## Roles: host, stays, goes (two guests), full (a host without room), turned_away (a guest), digs and follows (a
## host in the graveyard and its guest, who print the run they see and fight in it), fights and strikes (a host and
## a guest who hit, throw, rob and revive each other's world), leads, first, second and late (a host and three guests
## who travel together, share what lies there and what they learn, and die; the last one comes in the middle of a
## run), vanishes and left (a host that is gone while its guest waits in the dark between two maps), chats, talks and
## listens (a host and two guests who chat, show each other things and trade; one is gone in the middle of a trade),
## idle (a host that only walks about, for pictures and measuring), and crowd (a guest that does the same).

const MAP: String = "res://scenes/maps/test_map.tscn"
const DUNGEON: String = "res://scenes/maps/graveyard.tscn"
const HOME: String = "res://scenes/maps/estate.tscn"
const TIMEOUT: float = 40.0
## Open ground of the test map, where fights and strikes meet.
const FIELD: Vector3 = Vector3(0.0, 0.05, 30.0)
const DELAY: float = 0.08
const LOSS: float = 0.05

var role: String = ""
var port: int = 0
var shell: GameShell
var player: Player
var input: ScriptedInputSource
var failures: int = 0
var notices: Array[String] = []
var save_file: String = ""

## What was heard from a mirror, by kind.
var _heard: Dictionary[StringName, int] = {}


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	role = args[0]
	port = int(args[1])
	save_file = "user://net_%s_%d.json" % [role, OS.get_process_id()]
	# Whoever plays here keeps their settings, and the script its names.
	GameSettings.is_loaded = true
	NetSession.is_private = true
	NetSession.test_delay = DELAY
	NetSession.test_loss = LOSS
	_run.call_deferred()


func _run() -> void:
	var starts: Dictionary[String, String] = {"host": MAP, "full": MAP, "idle": MAP, "digs": DUNGEON, "fights": MAP, "chats": MAP}
	await play(starts.get(role, HOME), &"tank" if role in ["host", "idle", "fights", "chats"] else &"ranger")
	GameSettings.player_name = {"host": "Hosty", "leads": "Leader", "first": "First", "second": "Second", "late": "Late", "fights": "Fighter", "strikes": "Striker", "stays": "Stayer", "goes": "Goer", "chats": "Chatter", "talks": "Talker", "listens": "Listener"}.get(role, "Crowd")
	await call("_play_" + role)
	for suffix: String in ["", ".tmp", ".broken"]:
		DirAccess.remove_absolute(save_file + suffix)
	print("%s: %d wrong" % [role, failures])
	await ChipSound.stop_all(self)
	quit(failures)


## Loads a map and makes a character in slot 0.
func play(path: String, class_id: StringName) -> void:
	change_scene_to_packed(load(path) as PackedScene)
	await process_frame
	await process_frame
	take_over()
	GameSettings.use_defaults(self)
	var slots: CharacterSlots = shell.get_slots()
	slots.save_path = save_file
	slots.active = 0
	player.queue_class(class_id)
	await seconds(0.2)
	player.progression.queue_level(5)
	await seconds(0.2)
	slots.save_current()


## Plays by script in the map that is there now.
func take_over() -> void:
	shell = current_scene.get_node("Shell") as GameShell
	player = shell.get_player()
	(shell.get_node("StartMenu") as StartMenu).visible = false
	if input == null:
		input = ScriptedInputSource.new()
		root.add_child(input)
	player.input_source = input
	player.inventory.message.connect(func(text: String) -> void: notices.append(text))


func seconds(time: float) -> void:
	await create_timer(time).timeout


func check(what: String, is_right: bool, detail: Variant = "") -> void:
	if not is_right:
		failures += 1
		print("FAIL %s: %s (%s)" % [role, what, detail])


## Waits until something is so, and counts it as wrong if it never is.
func until(what: String, is_so: Callable, limit: float = TIMEOUT) -> void:
	var waited: float = 0.0
	while not is_so.call() and waited < limit:
		await seconds(0.05)
		waited += 0.05
	check(what, waited < limit, "never")


## Returns the mirror of someone by name, or null.
func mirror_of(username: String) -> PlayerMirror:
	for guest: NetSession.Guest in NetSession.current.guests.values() if NetSession.current != null else []:
		if guest.username == username and is_instance_valid(guest.mirror):
			return guest.mirror
	return null


func listen_to(other: Player) -> void:
	var hear: Callable = func(kind: StringName) -> void: _heard[kind] = _heard.get(kind, 0) + 1
	other.movement.motor.jumped.connect(func() -> void: hear.call(&"jumped"))
	other.movement.motor.landed.connect(func(_speed: float) -> void: hear.call(&"landed"))
	other.combat.attack_started.connect(func(_hand: CombatController.Hand, _attack: AttackData) -> void: hear.call(&"attack"))
	other.interactor.got_poked.connect(func(_by: Player) -> void: hear.call(&"poked"))


## Runs to and fro, jumps and strikes.
func step_about(time: float) -> void:
	var passed: float = 0.0
	while passed < time:
		input.move = Vector2(0.0, -1.0) if fmod(passed, 2.0) < 1.0 else Vector2(0.0, 1.0)
		input.jump = fmod(passed, 1.0) > 0.5
		input.attack = fmod(passed, 0.6) > 0.3
		await seconds(0.05)
		passed += 0.05
	input.release_all()


func join() -> void:
	check("the address is taken", NetSession.join(shell, "127.0.0.1:%d" % port).is_empty())


func arrive(map: String = MAP) -> void:
	# The own estate looks like the host's: the trip tells them apart.
	await until("is let in and in the host's map", func() -> bool: return (current_scene != null and current_scene.scene_file_path == map and current_scene.has_node("Shell")
		and not Travel.is_going() and NetSession.current != null and NetSession.current._in_trip == NetSession.current.trip))
	take_over()


func _play_host() -> void:
	listen_to(player)
	check("opens its game", NetSession.open(shell, port).is_empty())
	print("host: ready")
	await until("both guests are seen", func() -> bool: return mirror_of("Stayer") != null and mirror_of("Goer") != null)
	var guest: Player = mirror_of("Stayer").player if mirror_of("Stayer") != null else player
	check("a guest's class and level", guest.character_class.id == &"ranger" and guest.progression.level == 5, [guest.character_class.id, guest.progression.level])
	await step_about(2.0)
	# New gear, a wound and a status for the others to see.
	var hat: ItemInstance = ItemInstance.create(load("res://resources/items/top_hat.tres") as ItemData, ItemQuality.all()[6])
	player.inventory.wear_from_ground(hat)
	player.stats.take_damage(20.0)
	player.statuses.apply(load("res://resources/statuses/shelled.tres") as StatusData)
	await step_about(4.0)
	await until("was poked by the one who stays", func() -> bool: return _heard.get(&"poked", 0) > 0)
	await until("sees one leave", func() -> bool: return NetSession.current.guests.size() == 1)
	check("says so", "Goer has left" in notices, notices)
	await step_about(1.5)
	# And is gone without a word, like a closed window.


func _play_stays() -> void:
	join()
	await arrive()
	await until("sees the host and the other", func() -> bool: return mirror_of("Hosty") != null and mirror_of("Goer") != null)
	if failures > 0:
		return
	var host: Player = mirror_of("Hosty").player
	listen_to(host)
	check("the host's class", host.character_class.id == &"tank", host.character_class.id)
	check("the host's level", host.progression.level == 5, host.progression.level)
	check("its own character came along", player.character_class.id == &"ranger" and player.progression.level == 5)
	check("a mirror is not simulated", host.input_source == null and host.mirror != null and host.is_remote)
	var low: Vector3 = host.global_position
	var high: Vector3 = host.global_position
	var last: Vector3 = host.global_position
	var longest: float = 0.0
	for i: int in 240:
		await physics_frame
		low = low.min(host.global_position)
		high = high.max(host.global_position)
		longest = maxf(longest, last.distance_to(host.global_position))
		last = host.global_position
	check("the host is seen walking and jumping", high.z - low.z > 1.0 and high.y - low.y > 0.8, high - low)
	check("without jerks, however late the motions", longest < 0.8, longest)
	await until("its jumps, landings and attacks are heard", func() -> bool: return _heard.get(&"jumped", 0) > 0 and _heard.get(&"landed", 0) > 0 and _heard.get(&"attack", 0) > 0)
	await until("its new hat is seen", func() -> bool: return host.inventory.equipment.get_item(Equipment.Slot.HAT) != null)
	await until("its status and its wound are seen", func() -> bool: return host.statuses.has(&"shelled") and host.stats.health < host.stats.total_max_health(), 6.0)
	var before: float = host.stats.health
	host.stats.take_damage(5.0)
	check("what hits a mirror here does nothing", host.stats.health == before)
	player.interactor.poked.emit(host)
	await until("the other leaves", func() -> bool: return mirror_of("Goer") == null)
	await until("the host is gone and the own estate is back", func() -> bool: return NetSession.current == null and current_scene != null and current_scene.scene_file_path == HOME and current_scene.has_node("Shell") and not Travel.is_going())
	take_over()
	await seconds(0.5)
	check("with the character still there", player.character_class.id == &"ranger" and shell.get_slots().active == 0 and player.progression.level == 5)


func _play_goes() -> void:
	join()
	await arrive()
	await until("sees the host and the other", func() -> bool: return mirror_of("Hosty") != null and mirror_of("Stayer") != null)
	await step_about(5.0)
	NetSession.current.leave("Bye")
	await until("is back in the own estate", func() -> bool: return current_scene != null and current_scene.scene_file_path == HOME and not Travel.is_going())


func _play_full() -> void:
	check("opens its game", NetSession.open(shell, port).is_empty())
	for id: int in NetSession.MAX_PLAYERS - 1:
		NetSession.current._accepted[1000 + id] = true
	print("host: ready")
	await seconds(14.0)
	check("nobody came in", NetSession.current.guests.is_empty())


func _play_turned_away() -> void:
	var before: int = NetSession.protocol
	NetSession.protocol = 99
	join()
	await until("another version is refused", func() -> bool: return "That game is a different version" in notices and NetSession.current == null, 8.0)
	NetSession.protocol = before
	join()
	await until("a full game is refused", func() -> bool: return "That game is full" in notices and NetSession.current == null, 8.0)
	port += 7
	join()
	await until("a game that is not there gives up", func() -> bool: return NetSession.NO_ANSWER in notices and NetSession.current == null, 20.0)
	check("and nothing else happened", current_scene.scene_file_path == HOME and player.character_class.id == &"ranger")


## The rooms of this run alone, for someone who comes when the enemies have changed.
func rooms_seen() -> String:
	return "%d" % hash(_layout().placed.map(func(room: DungeonRoom) -> String: return "%s %s" % [room.name, room.global_position.snappedf(0.1)]))


## The rooms of this run and the enemies in them, as one line.
func run_seen() -> String:
	var layout: DungeonLayout = current_scene.find_children("*", "DungeonLayout", true, false)[0] as DungeonLayout
	var seen: PackedStringArray = []
	for room: DungeonRoom in layout.placed:
		var enemies: Array[Node] = room.find_children("*", "CharacterBody3D", true, false)
		seen.append("%s %s %s" % [room.name, room.global_position.snappedf(0.1), enemies.map(func(enemy: Node) -> String: return enemy.scene_file_path.get_file())])
	return "%d rooms %d" % [layout.placed.size(), hash(" | ".join(seen))]


func _play_digs() -> void:
	NetSession.open(shell, port)
	await seconds(1.0)
	print("run: ", run_seen())
	print("host: ready")
	await until("the guest is seen", func() -> bool: return mirror_of("Crowd") != null)
	await seconds(3.0)
	var layout: DungeonLayout = _layout()
	layout.placed[0].wake()
	await until("the guest's blows clear the first room", func() -> bool: return layout.placed[0].is_cleared)
	var encounter: BossEncounter = layout.find_children("*", "BossEncounter", true, false)[0] as BossEncounter
	player.global_position = encounter.global_position + encounter.global_basis.z * 9.0
	encounter.kills = encounter.kills_needed
	await until("the boss comes out", func() -> bool: return is_instance_valid(encounter.boss))
	await until("and stands", func() -> bool: return not encounter.boss.is_rising(), 8.0)
	player.global_position = player.global_position + Vector3.UP * 30.0
	encounter.boss._perform(Necromancer.Action.SUMMON, null)
	await seconds(3.0)
	Stats.find_in(encounter.boss).take_hit(Hit.make(1.0e6, DamageType.Kind.PHYSICAL, player.global_position, player))
	var chest: LootChest = encounter.get_parent().find_children("*", "LootChest", false, false)[0] as LootChest
	check("the boss leaves one chest", not chest.items.is_empty(), chest.items.size())
	await until("the guest opens it", func() -> bool: return chest.is_open)
	var lying: int = _all_lying().size()
	check("and all of it lies there", lying > 0, lying)
	await until("until the guest takes one", func() -> bool: return _all_lying().size() == lying - 1)
	await seconds(1.0)


func _layout() -> DungeonLayout:
	return current_scene.find_children("*", "DungeonLayout", true, false)[0] as DungeonLayout


func _play_follows() -> void:
	join()
	await arrive(DUNGEON)
	await until("the host is seen", func() -> bool: return mirror_of("Crowd") != null)
	await seconds(1.0)
	print("run: ", run_seen())
	var layout: DungeonLayout = _layout()
	var room: DungeonRoom = layout.placed[0]
	var here: Array[Node] = room.find_children("*", "Enemy", true, false)
	check("the sleepers lie unseen", here.size() > 0 and here.all(func(node: Node) -> bool: return (node as Enemy).dormant and not (node as Enemy).visible), here.size())
	await until("the room wakes here too", func() -> bool: return room.is_awake)
	check("and its flame walls burn", room.walls.is_empty() or room.walls[0].is_lit)
	await until("its enemies climb out", func() -> bool: return here.all(func(node: Node) -> bool: return not (node as Enemy).is_rising()))
	for node: Node in here:
		Stats.find_in(node).take_hit(Hit.make(1.0e5, DamageType.Kind.PHYSICAL, player.global_position, player))
	await until("cleared, the walls go out", func() -> bool: return room.is_cleared)
	check("the kills are its own", player.records.monsters_killed == here.size(), [player.records.monsters_killed, here.size()])
	var encounter: BossEncounter = layout.find_children("*", "BossEncounter", true, false)[0] as BossEncounter
	var saw_opening: Array[bool] = [false]
	encounter.opening.connect(func() -> void: saw_opening[0] = true)
	await until("the boss is out here too", func() -> bool: return is_instance_valid(encounter.boss))
	check("after the doors rattled", saw_opening[0])
	check("and makes its entrance", encounter.boss.is_entering() and encounter.is_presenting(), encounter.boss.entrance_left())
	await until("until it stands", func() -> bool: return not encounter.boss.is_rising(), 8.0)
	await until("what it raises is seen", func() -> bool: return encounter.get_parent().find_children("*", "Enemy", false, false).size() >= 4, 8.0)
	await until("and its fall", func() -> bool: return encounter.is_done)
	await until("the portal home is there", func() -> bool: return _door_to(HOME, encounter.get_parent()) != null)
	var chests: Array[Node] = []
	await until("and the chest, glowing", func() -> bool:
		chests.assign(encounter.get_parent().find_children("*", "LootChest", false, false))
		return chests.size() == 1 and (chests[0] as LootChest).best_quality() != null)
	(chests[0] as LootChest).open()
	await until("which opens when it is asked to", func() -> bool: return (chests[0] as LootChest).is_open)
	await until("and spills", func() -> bool: return _all_lying().size() > 0)
	await seconds(0.5)
	var bag: int = player.inventory.bag.items().size() + player.inventory.equipment.items().size()
	player.interactor._pick(_all_lying()[0], false)
	await until("what it takes is its own", func() -> bool: return player.inventory.bag.items().size() + player.inventory.equipment.items().size() == bag + 1)
	await seconds(0.5)


func _enemy_near(point: Vector3) -> Enemy:
	var best: Enemy = null
	for enemy: Enemy in WorldLink.current().enemies.values():
		if is_instance_valid(enemy) and not enemy.is_down() and (best == null or enemy.global_position.distance_to(point) < best.global_position.distance_to(point)):
			best = enemy
	return best


func _put(path: String, at: Vector3) -> Enemy:
	CreativeMenu.put_enemy(shell, path, at)
	return _enemy_near(at)


## Each part begins when the host sees the guest wear another thing: that is how the two keep in step.
func _play_fights() -> void:
	check("opens its game", NetSession.open(shell, port).is_empty())
	print("host: ready")
	await until("the guest is seen", func() -> bool: return mirror_of("Striker") != null)
	if failures > 0:
		return
	var guest: Player = mirror_of("Striker").player
	await until("on open ground", func() -> bool: return guest.global_position.distance_to(FIELD) < 1.0)
	# 1: a skeleton for the guest's bow.
	var target: Enemy = _put("res://scenes/enemies/skeleton.tscn", FIELD + Vector3(0.0, 0.2, -9.0))
	var shots: Array[int] = [0]
	shell.child_entered_tree.connect(func(node: Node) -> void: shots[0] += 1 if node is Projectile else 0)
	await until("the guest's arrows kill it", func() -> bool: return not is_instance_valid(target) or target.is_down())
	check("they are seen flying", shots[0] > 0, shots[0])
	check("and the kill is the guest's", is_instance_valid(target) and Stats.find_in(target).get_last_attacker() == guest)
	check("which is in nobody's records here, but teaches the host as much", player.records.monsters_killed == 0 and player.progression.xp > 0.0, [player.records.monsters_killed, player.progression.xp])
	# 2: one that hits the guest.
	await _part(guest, 1)
	var health: float = guest.stats.health
	var biter: Enemy = _put("res://scenes/enemies/skeleton.tscn", guest.global_position + Vector3(0.0, 0.2, -1.2))
	await until("a skeleton hurts the guest", func() -> bool: return guest.stats.health < health - 3.0)
	Stats.find_in(biter).take_hit(Hit.make(1.0e5, DamageType.Kind.PHYSICAL, player.global_position, player))
	check("the host's kill is the host's", player.records.monsters_killed == 1, player.records.monsters_killed)
	# 3: a status, a push and marks from the guest.
	await _part(guest, 2)
	var dummy: Enemy = _put("res://scenes/enemies/skeleton_brute.tscn", guest.global_position + Vector3(0.0, 0.2, -5.0))
	dummy.posted = true
	var statuses: Statuses = Statuses.find_in(dummy)
	await until("the guest's status is on it", func() -> bool: return statuses.has(&"burning") and statuses.all()[0].attacker == guest)
	await until("it burns", func() -> bool: return Stats.find_in(dummy).health < Stats.find_in(dummy).total_max_health())
	await until("and is thrown", func() -> bool: return dummy.global_position.y > 0.3)
	# 4: the host throws the guest, and a thief robs them.
	await _part(guest, 3)
	dummy.queue_free()
	Knockback.push(guest, Vector3(0.0, 9.0, 0.0))
	await _part(guest, 4)
	var thief: SkeletonThief = _put("res://scenes/enemies/skeleton_thief.tscn", guest.global_position + Vector3(0.0, 0.2, -1.2)) as SkeletonThief
	await until("a thief runs off with the guest's item", func() -> bool: return thief.is_fleeing())
	Stats.find_in(thief).take_damage(1.0e5)
	await seconds(0.5)
	check("and the item lies there once", _lying().filter(func(item: ItemInstance) -> bool: return item.data.id == &"leaf_pin").size() == 1, _lying().size())
	# 5: the guest goes down, and the host helps.
	await _part(guest, 5)
	await until("the guest is down", func() -> bool: return guest.is_downed())
	player.global_position = guest.global_position + Vector3(0.8, 0.0, 0.0)
	await seconds(0.3)
	input.interact = true
	await until("and is helped up", func() -> bool: return not guest.is_downed(), 8.0)
	input.interact = false
	# 6: what the guest paints and builds.
	await _part(guest, 6)
	await until("the guest's familiar walks here", func() -> bool: return Familiar.all_of(guest).size() == 1)
	await until("the guest's banner stands here", func() -> bool: return Build.all_of(guest).size() == 1)
	await until("and goes", func() -> bool: return Build.all_of(guest).is_empty())
	# 7: a crate.
	var crate: PhysicsProp = current_scene.get_node("PhysicsObjects/Crate3") as PhysicsProp
	var lay_at: Vector3 = crate.global_position
	await _part(guest, 7)
	await until("the guest moves a crate", func() -> bool: return crate.global_position.distance_to(lay_at) > 0.5)
	await _part(guest, 8)


func _lying() -> Array:
	return shell.find_children("*", "WorldItem", false, false).map(func(node: Node) -> ItemInstance: return (node as WorldItem).item)


## The tier of the guest's hat says which part is on.
func _part(guest: Player, number: int) -> void:
	await until("part %d begins" % number, func() -> bool:
		var hat: ItemInstance = guest.inventory.equipment.get_item(Equipment.Slot.HAT)
		return hat != null and hat.quality.rank >= number, 60.0)


func _begin_part(number: int) -> void:
	player.inventory.wear_from_ground(ItemInstance.create(load("res://resources/items/top_hat.tres") as ItemData, ItemQuality.all()[number]))
	await seconds(0.5)


func _play_strikes() -> void:
	join()
	await arrive()
	await until("the host is seen", func() -> bool: return mirror_of("Fighter") != null)
	if failures > 0:
		return
	var world: WorldLink = WorldLink.current()
	player.global_position = FIELD
	# 1
	await until("the host's skeleton is seen", func() -> bool: return _enemy_near(player.global_position) != null)
	var target: Enemy = _enemy_near(player.global_position)
	check("a guest's enemies are not simulated", not target.is_physics_processing() and Stats.find_in(target).mirrored)
	var moved: Vector3 = target.global_position
	var jerk: Array[float] = [0.0]
	var numbers: Array[int] = [0]
	Stats.find_in(target).damaged.connect(func(_amount: float, _type: DamageType.Kind, _critical: bool) -> void: numbers[0] += 1)
	var last: Array[Vector3] = [moved]
	await until("it falls to the bow", func() -> bool:
		if not is_instance_valid(target):
			return true
		jerk[0] = maxf(jerk[0], last[0].distance_to(target.global_position))
		last[0] = target.global_position
		var way: Vector3 = target.global_position - player.global_position
		input.aim = Vector2(way.x, way.z).normalized()
		input.look = (HitQuery.center_of(target) - player.combat.muzzle_at(player.global_position, input.aim)).normalized()
		input.view = input.look
		input.attack = not input.attack
		return target.is_down())
	input.release_all()
	check("it was seen walking", moved.distance_to(last[0]) > 1.0 and jerk[0] < 1.5, [moved.distance_to(last[0]), jerk[0]])
	check("every hit showed", numbers[0] > 0, numbers[0])
	await until("the reward comes back", func() -> bool: return player.records.monsters_killed == 1 and player.records.damage_dealt > 10.0, 4.0)
	await until("and the experience", func() -> bool: return player.progression.xp > 0.0, 4.0)
	# 2
	player.stats.reset()
	await _begin_part(1)
	await until("the host kills the skeleton that bit", func() -> bool: return player.stats.health < player.stats.total_max_health() and _enemy_near(player.global_position) == null)
	check("that is no kill of the guest's", player.records.monsters_killed == 1, player.records.monsters_killed)
	# 3
	await _begin_part(2)
	await until("the brute is seen", func() -> bool: return _enemy_near(player.global_position) != null)
	var brute: Enemy = _enemy_near(player.global_position)
	Statuses.find_in(brute).apply(load("res://resources/statuses/burning.tres") as StatusData, player, 1.0)
	await until("its own status is seen, and known as its own", func() -> bool: return Statuses.find_in(brute).stacks_of(&"burning", player) == 1)
	await seconds(1.0)
	Knockback.push(brute, Vector3(0.0, 18.0, 0.0))
	await until("what it throws flies here too", func() -> bool: return brute.global_position.y > 0.3)
	# 4
	await _begin_part(3)
	await until("the host throws it", func() -> bool: return player.global_position.y > 0.5)
	player.inventory.clear()
	var pin: ItemInstance = ItemInstance.create(load("res://resources/items/leaf_pin.tres") as ItemData)
	player.inventory.pick_up(pin)
	player.stats.reset()
	await _begin_part(4)
	await until("it is robbed", func() -> bool: return player.inventory.bag.items().is_empty())
	await until("and finds it on the ground when the thief falls", func() -> bool: return _lying().any(func(item: ItemInstance) -> bool: return item.data.id == &"leaf_pin"))
	# 5
	await _begin_part(5)
	player.stats.die()
	await until("it is down and helped up", func() -> bool: return not player.is_downed() and not player.stats.is_dead(), 12.0)
	# 6
	player.queue_class(&"caster")
	await seconds(0.3)
	player.inventory.wear_from_ground(ItemInstance.create(load("res://resources/items/paintbrush.tres") as ItemData, ItemQuality.all()[0]))
	await _begin_part(6)
	var brush: ItemInstance = player.inventory.equipment.get_item(Equipment.Slot.SPECIAL)
	((brush.data as SpecialData).moves[0] as Spell).cast(player, brush)
	await until("its familiar is seen beside it, and is its own", func() -> bool: return Familiar.all_of(player).size() == 1 and Ally.all_of(player).any(func(ally: Ally) -> bool: return ally.keeper == player))
	for spell: Spell in (load("res://resources/items/banner.tres") as SpecialData).moves:
		if spell is BuildSpell:
			spell.cast(player, brush)
	check("its banner stands", Build.all_of(player).size() == 1, Build.all_of(player).size())
	await seconds(1.5)
	for build: Build in Build.all_of(player):
		build.tear_down()
	# 7
	var crate: PhysicsProp = current_scene.get_node("PhysicsObjects/Crate3") as PhysicsProp
	var lay_at: Vector3 = crate.global_position
	check("crates do not move by themselves here", crate.freeze)
	await _begin_part(7)
	await seconds(0.5)
	Knockback.push(crate, Vector3(0.0, 4.0, 5.0))
	await until("a crate it pushes is seen moving", func() -> bool: return crate.global_position.distance_to(lay_at) > 0.5)
	var left: Array = world.enemies.values().filter(func(enemy: Enemy) -> bool: return not enemy.is_down())
	check("nobody is left who should be gone", left.size() == Familiar.all_of(player).size(), left)
	await _begin_part(8)


func _all_lying() -> Array[WorldItem]:
	var found: Array[WorldItem] = []
	for node: Node in get_nodes_in_group(WorldItem.GROUP):
		found.append(node as WorldItem)
	return found


func _door_to(map: String, under: Node = current_scene) -> TeleportDoor:
	for node: Node in under.find_children("*", "TeleportDoor", true, false):
		if (node as TeleportDoor).destination == map:
			return node as TeleportDoor
	return null


## Stands at a portal and uses it.
func _get_ready(door: TeleportDoor) -> void:
	player.global_position = door.global_position + door.global_basis.z * 1.2 + Vector3.UP * 0.1
	await seconds(0.4)
	shell._on_interacted(door)


## Until the leader wears a hat of this tier: the step that is on.
func _step(number: int) -> void:
	await until("step %d begins" % number, func() -> bool:
		var leader: PlayerMirror = mirror_of("Leader")
		var hat: ItemInstance = leader.player.inventory.equipment.get_item(Equipment.Slot.HAT) if leader != null else null
		return hat != null and hat.quality.rank >= number, 60.0)


## Until both guests have done their part of a step, which they say with a hat of its tier too.
func _all_did(number: int) -> void:
	for username: String in ["First", "Second"]:
		await _part(mirror_of(username).player, number)


func _sees(names: Array) -> bool:
	return NetSession.current != null and names.all(func(username: String) -> bool: return mirror_of(username) != null)


func _flag() -> String:
	return "user://net_flag_%d" % port


func _play_leads() -> void:
	check("opens its game", NetSession.open(shell, port).is_empty())
	print("host: ready")
	DirAccess.remove_absolute(_flag())
	await until("both are seen", func() -> bool: return _sees(["First", "Second"]))
	if failures > 0:
		return
	# 1 and 2: ready, and not any more.
	await _get_ready(_door_to(DUNGEON))
	check("one of three is ready", ReadyLine.text() == "Haunted Graveyard: 1 of 3 ready", ReadyLine.text())
	await _begin_part(1)
	await _all_did(1)
	player.global_position += Vector3(0.0, 0.0, 12.0)
	await until("walking away takes it back", func() -> bool: return ReadyLine.text().is_empty())
	await _begin_part(2)
	await until("the others are ready", func() -> bool: return ReadyLine.text() == "Haunted Graveyard: 2 of 3 ready")
	await _get_ready(_door_to(DUNGEON))
	await arrive(DUNGEON)
	check("the dark waited for everyone", _sees([]) and NetSession.current.is_complete() and not Party.is_waiting())
	print("run: ", run_seen())
	print("rooms: ", rooms_seen())
	check("grown for three", _layout().player_count == 3 and is_equal_approx(LootDropper.party_bonus, 0.7), [_layout().player_count, LootDropper.party_bonus])
	await until("both are seen there", func() -> bool: return _sees(["First", "Second"]))
	# 3: one item for two hands.
	var here: Vector3 = player.global_position
	WorldItem.spawn(shell, ItemInstance.create(load("res://resources/items/leaf_pin.tres") as ItemData, ItemQuality.all()[8]), here + Vector3(2.0, 0.0, 0.0))
	await _begin_part(3)
	await until("somebody takes it", func() -> bool: return _all_lying().is_empty())
	await _all_did(3)
	# 4: who has it drops it, and the host takes it.
	await _begin_part(4)
	await until("what a guest drops lies here", func() -> bool: return _all_lying().size() == 1)
	check("and is the same", _all_lying()[0].item.data.id == &"leaf_pin")
	check("the host takes it", player.interactor._pick(_all_lying()[0], false))
	# 5: experience.
	await _all_did(4)
	var victim: Enemy = _put("res://scenes/enemies/skeleton_brute.tscn", here + Vector3(0.0, 0.2, 2.0))
	Stats.find_in(victim).take_hit(Hit.make(1.0e5, DamageType.Kind.PHYSICAL, here, player))
	await _begin_part(5)
	await _all_did(5)
	# 6: a grave or a coffin.
	var graves: Array[Node] = _layout().find_children("*", "DugGrave", true, false)
	await _begin_part(6)
	await until("a guest searches a grave", func() -> bool: return graves.is_empty() or (graves[0] as DugGrave).is_searched)
	await _all_did(6)
	# 7: a warp stone, something on the ground, and someone who comes now.
	WorldItem.spawn(shell, ItemInstance.create(load("res://resources/items/dagger.tres") as ItemData, ItemQuality.all()[3]), here + Vector3(0.0, 0.0, 1.5))
	await _begin_part(7)
	await until("a guest's warp stone opens a portal", func() -> bool: return _door_to(HOME, shell) != null)
	FileAccess.open(_flag(), FileAccess.WRITE).close()
	await until("one more comes in", func() -> bool: return _sees(["Late"]), 60.0)
	DirAccess.remove_absolute(_flag())
	await _begin_part(8)
	await _get_ready(_door_to(HOME, shell))
	await arrive(HOME)
	await until("all are home", func() -> bool: return _sees(["First", "Second", "Late"]))
	check("with their characters", NetSession.friends().all(func(friend: Player) -> bool: return not friend.is_gone and friend.progression.level >= 5))
	# 9: another run, and everyone dies.
	await _begin_part(9)
	await _get_ready(_door_to(DUNGEON))
	await arrive(DUNGEON)
	print("again: ", run_seen())
	await until("all are seen again", func() -> bool: return _sees(["First", "Second", "Late"]))
	await until("one dies", func() -> bool: return mirror_of("First").player.is_gone)
	await _begin_part(10)
	await until("and two more", func() -> bool: return NetSession.friends().all(func(friend: Player) -> bool: return friend.is_gone))
	player.queue_perish()
	await _mourn()
	await until("everyone has a new one", func() -> bool: return _sees(["First", "Second", "Late"]) and NetSession.friends().all(func(friend: Player) -> bool: return not friend.is_gone and friend.character_class.id == &"caster"))
	await seconds(1.0)


## The own character is gone, and so is everyone's: all go home and choose another one.
func _mourn() -> void:
	await arrive(HOME)
	var slots: CharacterSlots = shell.get_slots()
	check("home without a character", slots.active < 0 and slots.visible and player.is_gone and not (shell.get_node("StartMenu") as StartMenu).visible, [slots.active, slots.visible, player.is_gone])
	check("and the old one is in the graveyard", slots.graveyard().size() == 1, slots.graveyard().size())
	slots.choose(0)
	(shell.get_node("ClassSelect/Cards") as ClassCards).chosen.emit(&"caster", &"")
	await until("a new one lives", func() -> bool: return not player.is_gone and player.character_class.id == &"caster" and slots.active == 0)


func _play_first() -> void:
	await _play_along(true)


func _play_second() -> void:
	await _play_along(false)


func _play_along(is_first: bool) -> void:
	join()
	await arrive(HOME)
	await until("the leader is seen", func() -> bool: return _sees(["Leader"]))
	if failures > 0:
		return
	await _step(1)
	await until("one of three is ready here too", func() -> bool: return ReadyLine.text() == "Haunted Graveyard: 1 of 3 ready")
	await _begin_part(1)
	await _step(2)
	check("and not any more", ReadyLine.text().is_empty(), ReadyLine.text())
	await _get_ready(_door_to(DUNGEON))
	await arrive(DUNGEON)
	print("run: ", run_seen())
	print("rooms: ", rooms_seen())
	# 3
	await _step(3)
	await until("the item is seen", func() -> bool: return _all_lying().size() == 1)
	player.interactor._pick(_all_lying()[0], false)
	await until("and gone", func() -> bool: return _all_lying().is_empty())
	await seconds(1.0)
	var pins: Array[ItemInstance] = player.inventory.bag.items().filter(func(item: ItemInstance) -> bool: return item.data.id == &"leaf_pin")
	print("grab: ", pins.size())
	await _begin_part(3)
	# 4
	await _step(4)
	if not pins.is_empty():
		player.inventory.apply(InventoryCommand.drop(pins[0]))
		check("dropped, it is the host's to put there", pins[0] not in player.inventory.bag.items())
	var learned: float = player.progression.xp
	await _begin_part(4)
	# 5
	await _step(5)
	await until("the host's kill teaches everyone near", func() -> bool: return player.progression.xp > learned or player.progression.level > 5)
	check("but is not theirs", player.records.monsters_killed == 0, player.records.monsters_killed)
	await _begin_part(5)
	await _step(6)
	check("what was dropped is taken", _all_lying().all(func(lying: WorldItem) -> bool: return lying.item.quality.rank < 8), _all_lying().size())
	var graves: Array[Node] = _layout().find_children("*", "DugGrave", true, false)
	if is_first and not graves.is_empty():
		(graves[0] as DugGrave).search(player)
	await until("the grave is open for all", func() -> bool: return graves.is_empty() or (graves[0] as DugGrave).is_searched)
	await _begin_part(6)
	await _step(7)
	if not is_first:
		player.warp_requested.emit(HOME)
	await until("the portal home is there", func() -> bool: return _door_to(HOME, shell) != null)
	await _go_on()


func _play_late() -> void:
	await until("it is time", func() -> bool: return FileAccess.file_exists(_flag()), 100.0)
	join()
	await arrive(DUNGEON)
	print("rooms: ", rooms_seen())
	await until("the leader is seen", func() -> bool: return _sees(["Leader"]))
	await until("what lies there is seen", func() -> bool: return _all_lying().any(func(lying: WorldItem) -> bool: return lying.item.data.id == &"dagger" and lying.item.quality.rank == 3))
	await until("the portal home too", func() -> bool: return _door_to(HOME, shell) != null)
	check("with its sign", _door_to(HOME, shell).sign_text == Party.HOME_TEXT, _door_to(HOME, shell).sign_text)
	var graves: Array[Node] = _layout().find_children("*", "DugGrave", true, false)
	check("and the grave is open", graves.is_empty() or (graves[0] as DugGrave).is_searched)
	await _go_on()


## Home through the portal, into another run, and dead.
func _go_on() -> void:
	await _step(8)
	await _get_ready(_door_to(HOME, shell))
	await arrive(HOME)
	check("the character came along", shell.get_slots().active == 0 and player.character_class.id == &"ranger" and not player.is_gone)
	await _step(9)
	await _get_ready(_door_to(DUNGEON))
	await arrive(DUNGEON)
	print("again: ", run_seen())
	await until("the leader is seen again", func() -> bool: return _sees(["Leader"]))
	if role != "first":
		await _step(10)
	player.queue_perish()
	var game_over: GameOverScreen = shell.get_node("GameOver") as GameOverScreen
	await until("it is over", func() -> bool: return game_over.visible)
	if role == "first":
		check("someone else can be watched", game_over.watch_next() and game_over.watched != player and (shell.get_node("FollowCamera") as FollowCamera).target == game_over.watched)
		await until("until nobody is left", func() -> bool: return game_over.watched == null, 60.0)
	await _mourn()
	await until("the host is gone, and the estate is its own", func() -> bool: return NetSession.current == null)
	await seconds(0.5)
	check("with the new character", current_scene.scene_file_path == HOME and player.character_class.id == &"caster" and not player.is_gone)


## Slow on the way, and then gone.
func _play_vanishes() -> void:
	check("opens its game", NetSession.open(shell, port).is_empty())
	print("host: ready")
	await until("the guest is seen", func() -> bool: return _sees(["Crowd"]))
	await _get_ready(_door_to(DUNGEON))
	await until("both go", func() -> bool: return Travel.is_going())
	# The word of it goes out late, too.
	await seconds(0.3)
	OS.delay_msec(6000)
	NetSession.current.close()
	await until("it goes on alone", func() -> bool: return not Travel.is_going())


func _play_left() -> void:
	join()
	await arrive(HOME)
	await until("the host is seen", func() -> bool: return _sees(["Crowd"]))
	await _get_ready(_door_to(DUNGEON))
	await until("waits in the dark", func() -> bool: return current_scene != null and current_scene.scene_file_path == DUNGEON and Party.is_waiting())
	await until("is home again without the host", func() -> bool: return NetSession.current == null and current_scene != null and current_scene.scene_file_path == HOME and not Travel.is_going())
	take_over()
	await seconds(0.5)
	check("with the character", player.character_class.id == &"ranger" and player.progression.level == 5 and not player.is_gone, player.character_class.id)


func _play_chats() -> void:
	check("opens its game", NetSession.open(shell, port).is_empty())
	print("host: ready")
	await until("both are seen", func() -> bool: return _sees(["Talker", "Listener"]))
	if failures > 0:
		return
	check("their coming is in the chat", _was_said("", "Talker is here") and _was_said("", "Listener is here"), _all_said())
	player.global_position = FIELD
	_own_only("dagger", 3)
	await _meet(1, ["Talker", "Listener"])
	# 2: something to show.
	var brute: Enemy = _put("res://scenes/enemies/skeleton_brute.tscn", FIELD + Vector3(0.0, 0.2, -14.0))
	brute.posted = true
	WorldItem.spawn(shell, ItemInstance.create(load("res://resources/items/club.tres") as ItemData, ItemQuality.all()[2]), FIELD + Vector3(-6.0, 0.0, 0.0))
	await _meet(2, ["Talker", "Listener"])
	await _watch()
	await until("which goes with what it showed", func() -> bool:
		if is_instance_valid(brute) and not brute.is_down():
			Stats.find_in(brute).take_hit(Hit.make(1.0e5, DamageType.Kind.PHYSICAL, player.global_position, player))
		return _ping_of("Talker") == null)
	await _meet(4, ["Talker", "Listener"])
	# 5: a trade with a guest; 6: the guests with each other; 7: with one who is gone in the middle.
	await _trade("Talker", true, "leaf_pin")
	await _meet(5, ["Talker", "Listener"])
	await _meet(6, ["Talker", "Listener"])
	var mine: ItemInstance = player.inventory.bag.items()[0]
	var cell: Vector2i = player.inventory.bag.cell_of(mine)
	player.trading.ask(mirror_of("Talker").player)
	await until("trades again", func() -> bool: return player.trading.session is RemoteTrade)
	player.queue_trade(TradeCommand.offer(mine))
	await _accept_when(func() -> bool: return player.trading.session.offers[1].items().size() == 1)
	await until("its item is out of the bag for the swap", func() -> bool: return player.trading.held().has(mine))
	check("but saved", JSON.stringify(CharacterSave.dict_of(player)).contains("leaf_pin"))
	await until("the other is gone", func() -> bool: return mirror_of("Talker") == null)
	await seconds(0.3)
	check("and it is back where it was", player.inventory.bag.items() == ([mine] as Array[ItemInstance]) and player.inventory.bag.cell_of(mine) == cell and player.trading.held().is_empty() and player.trading.session == null,
		[player.inventory.bag.items(), player.trading.session])
	check("as the chat says", _was_said("", "Talker has left"), _all_said())
	await _meet(7, ["Listener"])


func _play_talks() -> void:
	join()
	await arrive()
	await until("the others are seen", func() -> bool: return _sees(["Chatter", "Listener"]))
	if failures > 0:
		return
	player.global_position = FIELD + Vector3(1.5, 0.0, 0.0)
	_own_only("leaf_pin", 4)
	await _meet(1, ["Chatter", "Listener"])
	await _meet(2, ["Chatter", "Listener"])
	await until("the enemy and the item are here", func() -> bool: return WorldLink.current().enemies.size() > 0 and _all_lying().size() == 1)
	Talk.current().ping(FIELD)
	await seconds(1.2)
	Talk.current().ping(_all_lying()[0].global_position, _all_lying()[0])
	await seconds(1.2)
	player.emoted.emit(Emote.Kind.DANCE)
	var enemy: Enemy = WorldLink.current().enemies.values()[0]
	Talk.current().ping(enemy.global_position, enemy)
	await _meet(4, ["Chatter", "Listener"])
	await _trade("Chatter", false, "dagger")
	await _meet(5, ["Chatter", "Listener"])
	await _trade("Listener", true, "dandelion")
	await _meet(6, ["Chatter", "Listener"])
	# Agrees, swaps, and is gone before it can say so.
	var host: Player = mirror_of("Chatter").player
	await until("is asked again", func() -> bool: return player.trading.asked_by == host)
	player.trading.ask(host)
	await until("trades again", func() -> bool: return player.trading.session is RemoteTrade)
	player.queue_trade(TradeCommand.offer(player.inventory.bag.items()[0]))
	await _accept_when(func() -> bool: return player.trading.session.accepted[1])
	await until("has agreed", func() -> bool: return player.trading.session != null and player.trading.session.accepted[0], 5.0)
	NetSession.test_delay = 1000.0
	await until("has swapped", func() -> bool: return player.trading.session == null)
	check("its whole side", _bag() == (["leaf_pin"] as Array[String]), _bag())
	NetSession.current.leave("Bye")
	await until("is back in the own estate", func() -> bool: return current_scene != null and current_scene.scene_file_path == HOME and not Travel.is_going())


func _play_listens() -> void:
	join()
	await arrive()
	await until("the others are seen", func() -> bool: return _sees(["Chatter", "Talker"]))
	if failures > 0:
		return
	player.global_position = FIELD + Vector3(1.5, 0.0, 1.5)
	_own_only("dandelion", 5)
	await _meet(1, ["Chatter", "Talker"])
	await _meet(2, ["Chatter", "Talker"])
	await _watch()
	await until("which goes with what it showed", func() -> bool: return _ping_of("Talker") == null)
	await _meet(4, ["Chatter", "Talker"])
	await _meet(5, ["Chatter", "Talker"])
	await _trade("Talker", false, "dagger")
	await _meet(6, ["Chatter", "Talker"])
	await until("sees one leave", func() -> bool: return _was_said("", "Talker has left"))
	await _meet(7, ["Chatter"])


## Says which step is done, and waits until the others say so too.
func _meet(step: int, others: Array) -> void:
	Talk.current().say("step %d" % step)
	for username: String in others:
		await until("%s says step %d" % [username, step], func() -> bool: return _was_said(username, "step %d" % step), 60.0)


func _was_said(who: String, text: String) -> bool:
	return Talk.current() != null and Talk.current().lines.any(func(line: Talk.Line) -> bool: return line.who == who and line.text == text)


func _all_said() -> Array:
	return Talk.current().lines.map(func(line: Talk.Line) -> String: return line.who + ": " + line.text)


func _ping_of(username: String) -> Talk.Ping:
	for ping: Talk.Ping in Talk.shown():
		if ping.who == username:
			return ping
	return null


## Sees what the one who talks shows, and their dance.
func _watch() -> void:
	await until("a spot is shown", func() -> bool: return _ping_of("Talker") != null and not _ping_of("Talker").follows and _ping_of("Talker").place().distance_to(FIELD) < 0.1)
	await until("then the item", func() -> bool: return _ping_of("Talker") != null and _all_lying().size() == 1 and is_same(_ping_of("Talker").target, _all_lying()[0]))
	await until("then the enemy", func() -> bool: return _ping_of("Talker") != null and is_instance_valid(_ping_of("Talker").target) and _ping_of("Talker").target is Enemy)
	await until("by one who dances", func() -> bool: return (mirror_of("Talker").player.get_node("BlobVisual") as BlobVisual).is_emoting(), 3.0)


func _own_only(id: String, tier: int) -> void:
	player.inventory.clear()
	player.inventory.pick_up(ItemInstance.create(load("res://resources/items/%s.tres" % id) as ItemData, ItemQuality.all()[tier]))


func _bag() -> Array[String]:
	var ids: Array[String] = []
	for item: ItemInstance in player.inventory.bag.items():
		ids.append(String(item.data.id))
	return ids


## Everything in the own bag for everything in someone else's.
func _trade(username: String, is_asking: bool, gets: String) -> void:
	var friend: Player = mirror_of(username).player
	await until("stands beside %s" % username, func() -> bool: return friend.global_position.distance_to(player.global_position) < 2.2)
	if not is_asking:
		await until("%s asks for a trade" % username, func() -> bool: return player.trading.asked_by == friend)
	player.trading.ask(friend)
	await until("a trade begins", func() -> bool: return player.trading.session is RemoteTrade)
	player.queue_trade(TradeCommand.offer(player.inventory.bag.items()[0]))
	await _accept_when(func() -> bool: return player.trading.session.offers[1].items().size() == 1)
	await until("it is done", func() -> bool: return player.trading.session == null)
	check("for what was offered", _bag() == ([gets] as Array[String]) and "Traded" in notices, [_bag(), notices])


## Accepts once something is so, and again if an offer came in between.
func _accept_when(is_so: Callable) -> void:
	await until("has agreed", func() -> bool:
		var session: TradeSession = player.trading.session
		if session == null or session.accepted[0]:
			return true
		if is_so.call() and session.can_accept():
			player.queue_trade(TradeCommand.accept(session.revision))
		return false)


func _play_idle() -> void:
	NetSession.open(shell, port)
	print("host: ready")
	await step_about(60.0)


func _play_crowd() -> void:
	join()
	await arrive()
	await step_about(60.0)

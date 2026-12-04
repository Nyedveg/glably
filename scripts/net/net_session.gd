class_name NetSession
extends Node
## A game shared with friends, up to [constant MAX_PLAYERS] players in one map. One machine hosts: it
## opens the game it is playing, and the others join it there, at any time. Lives under the tree's root,
## so it outlasts maps; without one ([member current] is null) the game is played alone and nothing here
## runs. See docs/NETWORK.md for who decides what.
##
## Everyone's own player is simulated on their own machine alone. A [PlayerLink] there tells the others,
## where a [PlayerMirror] shows it. The world is the host's, see [WorldLink]. They go to other maps together, see
## [Party], and say things to each other, see [Talk]. Messages are calls on these four nodes, and everything in them
## is checked.

## Someone came or went, or the address for friends is known.
signal changed

const PORT: int = 24545
const MAX_PLAYERS: int = 6
const HOST_ID: int = 1
const MAX_NAME: int = 14
const DEFAULT_NAME: String = "Slime"
const MAP_FOLDER: String = "res://scenes/maps/"
const MIRROR_SCENE: String = "res://scenes/player/remote_player.tscn"
## Seconds to wait for the host's answer, over an address.
const PATIENCE: float = 8.0
## Seconds a newcomer has to say who it is, someone refused to leave, and someone let in to arrive.
const GREET_TIME: float = 5.0
const LEAVE_TIME: float = 2.0
const ARRIVE_TIME: float = 60.0
const NO_ANSWER: String = "No answer from that game"


## Another player in this game.
class Guest extends RefCounted:
	var id: int = 0
	var username: String = ""
	## Empty until it is told, see [method CharacterSave.look_of].
	var look: Dictionary = {}
	var statuses: Array = []
	## Shown in the map once its look and a motion are there.
	var mirror: PlayerMirror


## The game being shared, or null.
static var current: NetSession
## Machines with another number cannot play together. Raise it with every change of the messages.
static var protocol: int = 4
## Shown once the next map is there, like why the game is over.
static var farewell: String = ""
## For tests: messages go out this many seconds late, and this share of the motions is lost.
static var test_delay: float = 0.0
static var test_loss: float = 0.0
## Tests do not ask the router, nor call out on the network, nor use Steam.
static var is_private: bool = false

var is_hosting: bool = false
var port: int = PORT
## Seconds since this machine took part, in physics ticks.
var time: float = 0.0
## The others here, by their id.
var guests: Dictionary[int, Guest] = {}
## What the host said about the map: which one, a dungeon's seed and size, and the number of the [member trip]. For
## the host itself only once the party has travelled.
var invitation: Dictionary = {}
## How many times the party has travelled. What someone says who is still in the map before does not count.
var trip: int = 0
## The lobby on Steam its players are in, see [SteamLink]. 0 without Steam.
var lobby: int = 0
## Seconds this machine waits for the host's answer.
var patience: float = PATIENCE
## Bytes of motions told so far, for measuring.
var told_bytes: int = 0
var router: RouterPort
## What the host and the others tell each other about the world. Null in a session made by hand for a test.
var world: WorldLink
## Going to other maps together. Null in a session made by hand too.
var party: Party
## Chat, pings and the messages of trades. Null in a session made by hand as well.
var talk: Talk

var _shell: GameShell
var _link: PlayerLink
## Ids the host let in, and when it cuts off those who are not here yet.
var _accepted: Dictionary[int, bool] = {}
var _cut_off_at: Dictionary[int, float] = {}
## Names of those who were there before the host was, by id.
var _early: Dictionary[int, String] = {}
## Everyone who was here once and has not left, by id: travelling together is no coming and going.
var _met: Dictionary[int, String] = {}
## The [member trip] that led to the map played now.
var _in_trip: int = -1
## Messages held back by [member test_delay], each [when, to, method, arguments, node].
var _held_back: Array[Array] = []


## Opens the game played in a map for friends. Returns what went wrong, or nothing.
static func open(shell: GameShell, at_port: int = PORT) -> String:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	# Two more than may play, so that there is someone to tell that it is full.
	if peer.create_server(at_port, MAX_PLAYERS + 1) != OK:
		return "Port %d is taken by another game" % at_port
	var session: NetSession = host(shell, peer, at_port)
	if not is_private:
		session._let_friends_find_it()
	return ""


## Shares the game played in a map with those who come through [param peer].
static func host(shell: GameShell, peer: MultiplayerPeer, at_port: int = PORT) -> NetSession:
	var session: NetSession = _begin(shell, peer, at_port)
	session.is_hosting = true
	session.enter(shell)
	return session


## Goes to a friend's game with the character being played. Returns what is wrong with the address, or
## nothing; whatever happens later is said in the game.
static func join(shell: GameShell, address: String, at_port: int = PORT) -> String:
	address = address.strip_edges()
	if address.begins_with(SteamLink.PREFIX):
		var steam: SteamLink = SteamLink.start(shell.get_tree())
		return steam.join(shell, address.trim_prefix(SteamLink.PREFIX).to_int()) if steam != null else "Steam does not run"
	var parts: PackedStringArray = address.split(":")
	if parts.size() == 2 and parts[1].is_valid_int():
		at_port = int(parts[1])
	if parts.size() > 2 or parts[0].is_empty() or at_port < 1 or at_port > 65535:
		return "That is no address"
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if peer.create_client(parts[0], at_port) != OK:
		return "Cannot reach %s" % parts[0]
	visit(shell, peer, at_port)
	shell.tell("Looking for the game at %s" % parts[0])
	return ""


## Asks the host at the other end of [param peer] to be let in.
static func visit(shell: GameShell, peer: MultiplayerPeer, at_port: int = PORT) -> NetSession:
	var session: NetSession = _begin(shell, peer, at_port)
	session._shell = shell
	return session


static func _begin(shell: GameShell, peer: MultiplayerPeer, at_port: int) -> NetSession:
	if current != null:
		current.close()
	var session: NetSession = NetSession.new()
	session.name = "NetSession"
	session.port = at_port
	current = session
	session.world = WorldLink.new()
	session.world.name = "World"
	session.world.session = session
	session.add_child(session.world)
	session.party = Party.new()
	session.party.name = "Party"
	session.party.session = session
	session.add_child(session.party)
	session.talk = Talk.new()
	session.talk.name = "Talk"
	session.talk.session = session
	session.add_child(session.talk)
	shell.get_tree().root.add_child(session)
	session.multiplayer.multiplayer_peer = peer
	session.multiplayer.connected_to_server.connect(session._on_connected)
	session.multiplayer.connection_failed.connect(session._on_lost.bind(NO_ANSWER), CONNECT_DEFERRED)
	session.multiplayer.server_disconnected.connect(session._on_lost.bind("The host has left"), CONNECT_DEFERRED)
	session.multiplayer.peer_connected.connect(session._on_peer_came)
	session.multiplayer.peer_disconnected.connect(session._on_peer_left)
	return session


func _exit_tree() -> void:
	if current == self:
		_disconnect()


## Ends it for this machine: the others' players go, the own one plays on alone where it is.
func close() -> void:
	if current != self:
		return
	if world != null:
		world.let_go()
	_disconnect()
	for guest: Guest in guests.values():
		_hide(guest)
	guests.clear()
	if is_instance_valid(_link):
		_link.queue_free()
	get_parent().remove_child(self)
	queue_free()


## Leaves a friend's game for the own estate, or closes the own game.
func leave(reason: String = "") -> void:
	var shell: GameShell = _shell
	var was_guest: bool = not is_hosting and not invitation.is_empty()
	close()
	if is_instance_valid(shell):
		shell.go_home(reason, was_guest)
	else:
		farewell = reason


func _disconnect() -> void:
	current = null
	for connected: Signal in [multiplayer.connected_to_server, multiplayer.connection_failed, multiplayer.server_disconnected, multiplayer.peer_connected, multiplayer.peer_disconnected]:
		for connection: Dictionary in connected.get_connections():
			if (connection["callable"] as Callable).get_object() == self:
				connected.disconnect(connection["callable"] as Callable)
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if lobby != 0 and SteamLink.current != null:
		SteamLink.current.leave(lobby)


## The map [param shell] belongs to is played now.
func enter(shell: GameShell) -> void:
	_shell = shell
	for guest: Guest in guests.values():
		guest.mirror = null
	shell.tree_exiting.connect(_on_map_left.bind(shell), CONNECT_ONE_SHOT)
	_link = PlayerLink.new()
	_link.player = shell.get_player()
	_link.session = self
	_link.player.username = GameSettings.player_name
	_link.player.add_child(_link)
	_in_trip = trip
	world.enter(shell)
	# What was shown in the map before is not here.
	talk.pings.clear()
	if is_hosting:
		_let_early_in.call_deferred()
	elif not invitation.is_empty():
		post(HOST_ID, &"_arrive", [GameSettings.player_name, trip])


## Returns true while friends are here or on their way, or it is a friend's game: going elsewhere without the
## [Party] ends that.
func holds_map() -> bool:
	return not _accepted.is_empty() or (not is_hosting and not invitation.is_empty())


## Returns true in a game that is open to friends or a friend's: portals and warp stones are the [Party]'s then.
static func is_shared() -> bool:
	return current != null and (current.is_hosting or not current.invitation.is_empty())


## The friends' players in the map.
static func friends() -> Array[Player]:
	var found: Array[Player] = []
	for guest: Guest in current.guests.values() if current != null else []:
		if is_instance_valid(guest.mirror):
			found.append(guest.mirror.player)
	return found


## Everyone else who plays here with one of the players. Nobody alone.
static func party_of(player: Node) -> Array[Player]:
	var all: Array[Player] = friends()
	if current != null and current.is_in_map():
		all.append(current._shell.get_player())
	return all.filter(func(other: Player) -> bool: return other != player)


## For the host: the ids of all who play here or are on their way, its own first.
func everyone() -> Array[int]:
	var ids: Array[int] = [HOST_ID]
	ids.append_array(_accepted.keys())
	return ids


## For the host: whether all who are let in are in the map.
func is_complete() -> bool:
	return is_in_map() and _in_trip == trip and _accepted.keys().all(func(id: int) -> bool: return guests.has(id))


func is_in_map() -> bool:
	return is_instance_valid(_shell)


## The map everyone goes back to.
func home() -> String:
	return _shell.get_slots().home_map


func is_home() -> bool:
	return _shell.get_parent().scene_file_path == home()


## Goes on to the party's next map, where everyone comes in anew.
func set_out(data: Dictionary) -> void:
	invitation = data
	trip = NetCheck.whole(data.get("trip"))
	guests.clear()
	_early.clear()
	for id: int in _accepted:
		_cut_off_at[id] = time + ARRIVE_TIME
	Travel.go(get_tree(), _shell.get_slots(), str(data["map"]), true)


## Returns true on a machine that plays in a friend's game: there the world is only shown.
static func is_guest() -> bool:
	return current != null and not current.is_hosting and not current.invitation.is_empty()


## Returns true if this machine decides about a thing: about its own player and what that one has built, and
## if it is no guest, about the world. Always true without friends.
static func decides(node: Node) -> bool:
	if node is Player:
		return (node as Player).mirror == null
	if current == null:
		return true
	var build: Build = Build.find_in(node) if node != null else null
	if build != null:
		return is_instance_valid(build.owner_player) and build.owner_player.mirror == null
	return not is_guest()


## How many play here, with oneself.
func count() -> int:
	return guests.size() + 1


## What a game calls out on the network, see [LanFinder].
func description() -> Dictionary:
	return {"game": "glably", "protocol": protocol, "name": GameSettings.player_name, "players": count(), "port": port}


## What a machine tells the host about itself before it is let in.
static func greeting() -> Dictionary:
	return {"protocol": protocol, "items": item_hash()}


## Why a machine with this greeting cannot come in, or nothing. [param taken] places are taken.
static func refusal(data: Dictionary, taken: int) -> String:
	if data.get("protocol") is not int or data.get("protocol") != protocol or data.get("items") is not int or data.get("items") != item_hash():
		return "That game is a different version"
	return "That game is full" if taken >= MAX_PLAYERS else ""


## A number for the items this build knows.
static func item_hash() -> int:
	var files: PackedStringArray = ResourceLoader.list_directory(CharacterSave.ITEM_FOLDER.trim_suffix("/"))
	files.sort()
	return hash("".join(files))


## A name as it can be shown: letters the font has, none too long, never empty.
static func clean_name(text: String) -> String:
	var kept: String = PixelFont.readable(text.strip_edges(), MAX_NAME)
	return kept if not kept.strip_edges().is_empty() else DEFAULT_NAME


## An attack as it is told: the name of its file. Empty for none.
static func name_of(attack: AttackData) -> String:
	return NetCheck.name_of(attack, NetCheck.ATTACKS)


## Returns the attack with a name, or null.
static func attack_of(attack_name: String) -> AttackData:
	return NetCheck.resource_of(NetCheck.ATTACKS, attack_name) as AttackData


## Returns the player with an id in the map, or null.
func player_of(id: int) -> Player:
	if id == multiplayer.get_unique_id():
		return _shell.get_player() if is_instance_valid(_shell) else null
	var mirror: PlayerMirror = guests[id].mirror if guests.has(id) else null
	return mirror.player if is_instance_valid(mirror) else null


## Returns the id of whoever plays [param player], or 0 for nobody.
func id_of(player: Player) -> int:
	if is_instance_valid(_shell) and player == _shell.get_player():
		return multiplayer.get_unique_id()
	for guest: Guest in guests.values():
		if is_instance_valid(guest.mirror) and guest.mirror.player == player:
			return guest.id
	return 0


# --- What the own player tells everyone, see PlayerLink ---

func tell_motion(bytes: PackedByteArray) -> void:
	for id: int in guests:
		told_bytes += bytes.size()
		post(id, &"_take_motion", [bytes], false)


func tell_event(kind: StringName, args: Array) -> void:
	post_all(&"_take_event", [time, String(kind), args])


func tell_look(look: Dictionary) -> void:
	post_all(&"_take_look", [look])


func tell_statuses(all: Array) -> void:
	post_all(&"_take_statuses", [all])


# --- Coming in ---

func _on_peer_came(id: int) -> void:
	if is_hosting:
		_cut_off_at[id] = time + GREET_TIME


func _on_connected() -> void:
	post(HOST_ID, &"_greet", [greeting()])


@rpc("any_peer", "reliable")
func _greet(data: Dictionary) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not is_hosting or _accepted.has(id):
		return
	var reason: String = refusal(data, _accepted.size() + 1)
	if reason.is_empty() and (not is_in_map() or Travel.is_going()):
		reason = "That game is between two maps, try again"
	if reason.is_empty() and lobby != 0 and not SteamLink.current.knows(lobby, multiplayer.multiplayer_peer, id):
		reason = "That game is for friends only"
	if reason.is_empty():
		_accepted[id] = true
		_cut_off_at[id] = time + ARRIVE_TIME
		var asked: Dictionary = _shell.invitation()
		asked["trip"] = trip
		post(id, &"_welcome", [asked])
	else:
		_cut_off_at[id] = time + LEAVE_TIME
		post(id, &"_refuse", [reason])


@rpc("authority", "reliable")
func _refuse(reason: String) -> void:
	leave.call_deferred(reason.left(60))


## The host's map, where the character goes on.
@rpc("authority", "reliable")
func _welcome(data: Dictionary) -> void:
	var map: String = str(data.get("map", ""))
	if is_hosting or not invitation.is_empty():
		return
	if not is_instance_valid(_shell) or Travel.is_going() or _shell.get_player().is_downed() or not is_map(map):
		leave.call_deferred("Could not go there")
		return
	set_out(data)


## Returns true for the path of a map of the game.
static func is_map(path: String) -> bool:
	return path.begins_with(MAP_FOLDER) and path.ends_with(".tscn") and not path.contains("..") and ResourceLoader.exists(path)


## Someone let in has loaded the map of the host's [member trip]. The host may still be on its own way there.
@rpc("any_peer", "reliable")
func _arrive(username: String, at_trip: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not is_hosting or not _accepted.has(id) or guests.has(id) or at_trip != trip:
		return
	if _in_trip == trip and _link != null:
		_let_in(id, username)
	else:
		_early[id] = username


func _let_early_in() -> void:
	for id: int in _early:
		if _accepted.has(id) and is_in_map():
			_let_in(id, _early[id])
	_early.clear()


func _let_in(id: int, username: String) -> void:
	for other: Guest in guests.values():
		post(id, &"_meet", [other.id, other.username])
		post(other.id, &"_meet", [id, clean_name(username)])
	post(id, &"_meet", [HOST_ID, GameSettings.player_name])
	_cut_off_at.erase(id)
	_add(id, username)
	world.greet(id)
	party.greet(id)


## The host says who is here.
@rpc("authority", "reliable")
func _meet(id: int, username: String) -> void:
	if not is_hosting and id != multiplayer.get_unique_id() and guests.size() < MAX_PLAYERS:
		_add(id, username)


func _add(id: int, username: String) -> void:
	var guest: Guest = Guest.new()
	guest.id = id
	guest.username = clean_name(username)
	guests[id] = guest
	if is_in_map() and not _met.has(id):
		_announce("%s is here" % guest.username)
	_met[id] = guest.username
	if is_instance_valid(_link):
		# How the own player looks and what runs on it is news to them.
		post(id, &"_take_look", [_link.look])
		post(id, &"_take_statuses", [_link.statuses()])
	changed.emit()


## A notice, which can also be read later in the chat.
func _announce(text: String) -> void:
	_shell.tell(text)
	if talk != null:
		talk.note(text)


# --- Going ---

func _on_peer_left(id: int) -> void:
	_accepted.erase(id)
	_cut_off_at.erase(id)
	_early.erase(id)
	if guests.has(id):
		_hide(guests[id])
		guests.erase(id)
	if _met.has(id) and is_in_map():
		_announce("%s has left" % _met[id])
	_met.erase(id)
	changed.emit()


func _on_lost(reason: String) -> void:
	if current == self:
		leave(reason)


func _on_map_left(shell: GameShell) -> void:
	if _shell == shell:
		_shell = null
		_link = null
		world.leave()


func _hide(guest: Guest) -> void:
	if is_instance_valid(guest.mirror):
		guest.mirror.player.queue_free()
	guest.mirror = null


# --- What others tell about their players ---

@rpc("any_peer", "unreliable")
func _take_motion(bytes: PackedByteArray) -> void:
	var guest: Guest = guests.get(multiplayer.get_remote_sender_id())
	var motion: PlayerMotion = PlayerMotion.unpack(bytes) if guest != null and is_instance_valid(_shell) else null
	if motion == null:
		return
	if not is_instance_valid(guest.mirror):
		if guest.look.is_empty():
			return
		_show(guest, motion)
	guest.mirror.receive(motion)


@rpc("any_peer", "reliable")
func _take_event(at: float, kind: String, args: Array) -> void:
	var guest: Guest = guests.get(multiplayer.get_remote_sender_id())
	if guest != null and is_instance_valid(guest.mirror):
		guest.mirror.hear(at, StringName(kind), args)


@rpc("any_peer", "reliable")
func _take_look(look: Dictionary) -> void:
	var guest: Guest = guests.get(multiplayer.get_remote_sender_id())
	if guest != null:
		guest.look = look
		if is_instance_valid(guest.mirror):
			guest.mirror.wear(look)


@rpc("any_peer", "reliable")
func _take_statuses(all: Array) -> void:
	var guest: Guest = guests.get(multiplayer.get_remote_sender_id())
	if guest != null:
		guest.statuses = all
		if is_instance_valid(guest.mirror):
			guest.mirror.carry(all)


## Puts someone into the map, where their first motion says.
func _show(guest: Guest, motion: PlayerMotion) -> void:
	var body: Player = (load(MIRROR_SCENE) as PackedScene).instantiate() as Player
	body.name = "Remote%d" % guest.id
	body.username = guest.username
	body.position = motion.position
	guest.mirror = body.get_node("Mirror") as PlayerMirror
	guest.mirror.session = self
	_shell.add_child(body)
	guest.mirror.wear(guest.look)
	guest.mirror.carry(guest.statuses)


# --- Sending ---

func _physics_process(delta: float) -> void:
	time += delta
	while not _held_back.is_empty() and _held_back[0][0] <= time:
		var held: Array = _held_back.pop_front()
		_send(held[1] as int, held[2] as StringName, held[3] as Array, held[4] as Node)
	if not is_hosting:
		if invitation.is_empty() and time > patience:
			leave(NO_ANSWER)
		return
	for id: int in _cut_off_at.keys():
		if time > _cut_off_at[id]:
			_cut_off_at.erase(id)
			_accepted.erase(id)
			multiplayer.multiplayer_peer.disconnect_peer(id)


func post_all(method: StringName, args: Array, on: Node = self) -> void:
	for id: int in guests:
		post(id, method, args, true, on)


## Every message goes through here: a call on this node, or on [param on].
func post(to: int, method: StringName, args: Array, is_reliable: bool = true, on: Node = self) -> void:
	if test_delay <= 0.0:
		_send(to, method, args, on)
	elif is_reliable or randf() >= test_loss:
		_held_back.append([time + test_delay, to, method, args, on])


func _send(to: int, method: StringName, args: Array, on: Node) -> void:
	if multiplayer.get_peers().has(to):
		on.callv(&"rpc_id", [to, method] + args)


func _let_friends_find_it() -> void:
	var finder: LanFinder = LanFinder.new()
	finder.describe = description
	add_child(finder)
	router = RouterPort.new()
	router.port = port
	router.answered.connect(changed.emit)
	add_child(router)

class_name SteamLink
extends Node
## Friends over Steam: a game opened here is in a lobby that Steam shows to the host's friends, and the machines reach
## each other through Steam, without an address or an open port. Everything above that is the same [NetSession].
##
## Uses the GodotSteam extension in addons/ by name only, so the game also runs without it and without Steam.
## Steam is started when someone looks for friends there or opens a game, never before: it shows the game as being
## played. Lives under the tree's root from then on.

## A friend's game was found or is gone, or someone was asked to come.
signal changed

## Valve's number for trying things out, which Steam calls Spacewar. Glably needs its own before it is given to others.
const APP_ID: int = 480
## What such a game is called where an address is expected: this and the lobby's number.
const PREFIX: String = "steam:"
const API: StringName = &"Steam"
const PEER: StringName = &"SteamMultiplayerPeer"
## Seconds Steam has for a lobby, and the host for an answer: the way through Steam takes longer to find.
const PATIENCE: float = 20.0
## Seconds between two looks at what friends play.
const LOOK_TIME: float = 3.0
const MAX_GAMES: int = 12

# Steam's own numbers.
const INIT_OK: int = 0
const LOBBY_FRIENDS_ONLY: int = 1
const RESULT_OK: int = 1
const FRIENDS: int = 4
const OFFLINE: int = 0

enum Wish { NOTHING, OPEN, JOIN }

## Steam as started by this game, or null.
static var current: SteamLink
## For tests: answers in Steam's place, and has a [code]new_peer()[/code].
static var stand_in: Object

## Friends' games by lobby, kept while [member is_looking].
var games: Dictionary[int, LanFinder.Game] = {}
var is_looking: bool = false:
	set(value):
		is_looking = value
		_look_in = 0.0
## Friends asked to come into the lobby.
var asked: Dictionary[int, bool] = {}

var _api: Object
var _wish: Wish = Wish.NOTHING
## The lobby to join.
var _wished: int = 0
var _left: float = 0.0
## Where it was wished, and the game with friends at that moment.
var _shell: GameShell
var _before: NetSession
var _look_in: float = 0.0
## Lobbies this machine was invited to.
var _invited: Dictionary[int, bool] = {}


## Returns true if Steam can be used: the extension is there and Steam runs on this machine.
static func is_there() -> bool:
	var api: Object = _find()
	return api != null and bool(api.call(&"isSteamRunning"))


static func _find() -> Object:
	if stand_in != null:
		return stand_in
	return Engine.get_singleton(API) if not NetSession.is_private and Engine.has_singleton(API) and ClassDB.class_exists(PEER) else null


## Starts Steam for this game, once. Returns null if it does not want to.
static func start(tree: SceneTree) -> SteamLink:
	if current != null or not is_there():
		return current
	var api: Object = _find()
	var answer: Dictionary = api.call(&"steamInitEx", APP_ID, false)
	if int(str(answer.get("status", 1))) != INIT_OK:
		push_warning("Steam: %s" % answer.get("verbal", ""))
		return null
	current = SteamLink.new()
	current.name = "SteamLink"
	current._api = api
	current.process_mode = Node.PROCESS_MODE_ALWAYS
	api.connect(&"lobby_created", current._on_lobby_created)
	api.connect(&"lobby_joined", current._on_lobby_joined)
	api.connect(&"lobby_data_update", current._on_lobby_data)
	api.connect(&"lobby_invite", current._on_invited)
	api.connect(&"join_requested", current._on_join_requested)
	api.call(&"initRelayNetworkAccess")
	if GameSettings.player_name == NetSession.DEFAULT_NAME:
		GameSettings.player_name = NetSession.clean_name(str(api.call(&"getPersonaName")))
	tree.root.add_child(current)
	return current


func _exit_tree() -> void:
	if current == self:
		current = null


func _process(delta: float) -> void:
	_api.call(&"run_callbacks")
	if _wish != Wish.NOTHING:
		_left -= delta
		if _left <= 0.0:
			_give_up("Steam does not answer")
	if is_looking:
		_look_in -= delta
		if _look_in <= 0.0:
			_look_in = LOOK_TIME
			_look()


# --- Opening and joining ---

## Opens the game played in a map for friends on Steam. Returns what is wrong, or nothing; the rest is said in the game.
func open(shell: GameShell) -> String:
	if not _wants(Wish.OPEN, shell):
		return "Steam is still busy"
	_api.call(&"createLobby", LOBBY_FRIENDS_ONLY, NetSession.MAX_PLAYERS)
	return ""


## Goes to the game of a lobby with the character being played. Returns what is wrong, or nothing.
func join(shell: GameShell, lobby: int) -> String:
	if lobby <= 0:
		return "That is no address"
	if not _wants(Wish.JOIN, shell):
		return "Steam is still busy"
	_wished = lobby
	shell.tell("Looking for the game on Steam")
	_api.call(&"joinLobby", lobby)
	return ""


## Leaves a lobby: its game is over for this machine.
func leave(lobby: int) -> void:
	asked.clear()
	_api.call(&"leaveLobby", lobby)


func _wants(wish: Wish, shell: GameShell) -> bool:
	if _wish != Wish.NOTHING:
		return false
	_wish = wish
	_left = PATIENCE
	_shell = shell
	_before = NetSession.current
	return true


func _give_up(reason: String) -> void:
	_wish = Wish.NOTHING
	if is_instance_valid(_shell):
		_shell.tell(reason)
	changed.emit()


func _on_lobby_created(result: int, lobby: int) -> void:
	if _wish != Wish.OPEN:
		# Too late, nobody waits for it any more.
		_api.call(&"leaveLobby", lobby)
		return
	if result != RESULT_OK:
		_give_up("Steam opens no game now")
		return
	var peer: MultiplayerPeer = _new_peer()
	if not _can_begin() or peer.call(&"create_host", 0) != OK:
		_api.call(&"leaveLobby", lobby)
		_give_up("Could not open the game on Steam")
		return
	_wish = Wish.NOTHING
	var session: NetSession = NetSession.host(_shell, peer)
	session.lobby = lobby
	session.changed.connect(_describe.bind(session))
	_describe(session)
	_shell.tell("Open to your friends on Steam")
	changed.emit()


func _on_lobby_joined(lobby: int, _permissions: int, _is_locked: bool, response: int) -> void:
	# Whoever opens a lobby is told that they came in, too.
	if _wish == Wish.OPEN or (NetSession.current != null and NetSession.current.lobby == lobby):
		return
	if _wish != Wish.JOIN or lobby != _wished:
		_api.call(&"leaveLobby", lobby)
		return
	if response != RESULT_OK:
		_give_up("That game is full or over")
		return
	var peer: MultiplayerPeer = _new_peer()
	if _api.call(&"getLobbyData", lobby, "game") != "glably" or not _can_begin() or peer.call(&"create_client", _api.call(&"getLobbyOwner", lobby), 0) != OK:
		_api.call(&"leaveLobby", lobby)
		_give_up("Could not go there")
		return
	_wish = Wish.NOTHING
	# Steam's peers listen on every machine. Only the host is spoken to here.
	peer.refuse_new_connections = true
	var session: NetSession = NetSession.visit(_shell, peer)
	session.lobby = lobby
	session.patience = PATIENCE


## The map it was wished in is still played, and no other game has been opened or joined since.
func _can_begin() -> bool:
	return is_instance_valid(_shell) and _shell.is_inside_tree() and not Travel.is_going() and NetSession.current == (_before if is_instance_valid(_before) else null)


func _new_peer() -> MultiplayerPeer:
	var peer: MultiplayerPeer = (stand_in.call(&"new_peer") if stand_in != null else ClassDB.instantiate(PEER)) as MultiplayerPeer
	# Guests hear each other through the host.
	peer.set(&"server_relay", true)
	return peer


## What friends read about the game before they come.
func _describe(session: NetSession) -> void:
	var about: Dictionary = session.description()
	for key: String in about:
		_api.call(&"setLobbyData", session.lobby, key, str(about[key]))


## For the host: whether someone who came through Steam may come in: a friend, or someone in the lobby.
func knows(lobby: int, peer: MultiplayerPeer, id: int) -> bool:
	var who: int = peer.call(&"get_steam_id_for_peer_id", id)
	if who == 0:
		return false
	if _api.call(&"hasFriend", who, FRIENDS):
		return true
	for index: int in int(str(_api.call(&"getNumLobbyMembers", lobby))):
		if _api.call(&"getLobbyMemberByIndex", lobby, index) == who:
			return true
	return false


# --- Friends ---

## The names of the friends who are online, by their number, in the order of the alphabet.
func friends_online() -> Dictionary[int, String]:
	var names: Dictionary[int, String] = {}
	for id: int in _friends():
		if _api.call(&"getFriendPersonaState", id) != OFFLINE:
			names[id] = _name_of(id)
	var ids: Array[int] = names.keys()
	ids.sort_custom(func(one: int, other: int) -> bool: return names[one].naturalnocasecmp_to(names[other]) < 0)
	var sorted: Dictionary[int, String] = {}
	for id: int in ids:
		sorted[id] = names[id]
	return sorted


## Asks a friend to come into the game being shared.
func invite(id: int) -> void:
	if NetSession.current != null and NetSession.current.lobby != 0 and _api.call(&"inviteUserToLobby", NetSession.current.lobby, id):
		asked[id] = true
		changed.emit()


func _friends() -> Array[int]:
	var ids: Array[int] = []
	for index: int in int(str(_api.call(&"getFriendCount", FRIENDS))):
		ids.append(int(str(_api.call(&"getFriendByIndex", index, FRIENDS))))
	return ids


## A friend's name in letters the font has. Names without any are told apart by their number.
func _name_of(id: int) -> String:
	var known: String = NetSession.clean_name(str(_api.call(&"getFriendPersonaName", id)))
	return known if known != NetSession.DEFAULT_NAME else "Friend %d" % (id % 10000)


## Asks Steam about the lobbies friends are in, and those this machine was invited to.
func _look() -> void:
	var lobbies: Dictionary[int, bool] = _invited.duplicate()
	for id: int in _friends():
		var played: Dictionary = _api.call(&"getFriendGamePlayed", id)
		var lobby: int = int(str(played.get("lobby", 0)))
		if int(str(played.get("id", 0))) == APP_ID and lobby != 0:
			lobbies[lobby] = true
	for lobby: int in games.keys():
		if not lobbies.has(lobby):
			_forget(lobby)
	for lobby: int in lobbies:
		_api.call(&"requestLobbyData", lobby)


## Steam knows more about a lobby. Others than Glably play under [constant APP_ID] too, and what it says comes from anyone.
func _on_lobby_data(is_known: bool, lobby: int, _member: int) -> void:
	if not is_looking:
		return
	if not is_known or _api.call(&"getLobbyData", lobby, "game") != "glably":
		_invited.erase(lobby)
		_forget(lobby)
		return
	if not games.has(lobby) and games.size() >= MAX_GAMES:
		return
	var game: LanFinder.Game = games.get(lobby, LanFinder.Game.new())
	var before: String = "%s %d" % [game.host, game.players]
	game.address = PREFIX + str(lobby)
	game.host = NetSession.clean_name(str(_api.call(&"getLobbyData", lobby, "name")))
	game.players = clampi(int(str(_api.call(&"getLobbyData", lobby, "players"))), 1, 99)
	var is_new: bool = not games.has(lobby)
	games[lobby] = game
	if is_new or before != "%s %d" % [game.host, game.players]:
		changed.emit()


func _forget(lobby: int) -> void:
	if games.erase(lobby):
		changed.emit()


## A friend asks this machine to come. Their game is listed under Join.
func _on_invited(inviter: int, lobby: int, _game: int) -> void:
	_invited[lobby] = true
	get_tree().call_group(&"start_menus", &"say", "%s invites you: Main menu, Join" % _name_of(inviter))


## Accepted in Steam's own window.
func _on_join_requested(lobby: int, _friend: int) -> void:
	get_tree().call_group(&"start_menus", &"accept", PREFIX + str(lobby))

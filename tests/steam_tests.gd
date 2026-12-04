class_name SteamTests
extends RefCounted
## Friends over Steam, with a double in Steam's place: starting it, opening a lobby, joining one, who may come in,
## friends' games and invitations, and that nothing changes without Steam. The real one was only tried by hand.

const HOST: int = 76561197960265729
const FRIEND: int = 76561197960265730
const MEMBER: int = 76561197960265731
const STRANGER: int = 76561197960265732
const LOBBY: int = 109775240000000077
const OTHERS_LOBBY: int = 109775240000000078


## Answers in Steam's place and keeps what it was asked to do.
class Double extends RefCounted:
	signal lobby_created(result: int, lobby: int)
	signal lobby_joined(lobby: int, permissions: int, is_locked: bool, response: int)
	signal lobby_data_update(is_known: bool, lobby: int, member: int)
	signal lobby_invite(inviter: int, lobby: int, game: int)
	signal join_requested(lobby: int, friend: int)

	var runs: bool = true
	var starts: bool = true
	var done: Array[Array] = []
	var friends: Dictionary[int, String] = {FRIEND: "Zoe", FRIEND + 10: "anna", FRIEND + 20: "Offline", FRIEND + 30: "\u96ea"}
	var played: Dictionary[int, Dictionary] = {}
	var data: Dictionary[int, Dictionary] = {}
	var peer: DoublePeer
	var refuses_peer: bool = false

	func new_peer() -> MultiplayerPeer:
		peer = DoublePeer.new()
		peer.fails = refuses_peer
		return peer

	func isSteamRunning() -> bool:
		return runs

	func steamInitEx(app: int, embeds: bool) -> Dictionary:
		done.append(["init", app, embeds])
		return {"status": 0 if starts else 1, "verbal": ""}

	func run_callbacks() -> void:
		done.append(["callbacks"])

	func initRelayNetworkAccess() -> void:
		pass

	func getPersonaName() -> String:
		return "Nia of Steam and more"

	func createLobby(type: int, size: int) -> void:
		done.append(["create", type, size])

	func joinLobby(lobby: int) -> void:
		done.append(["join", lobby])

	func leaveLobby(lobby: int) -> void:
		done.append(["leave", lobby])

	func getLobbyOwner(_lobby: int) -> int:
		return HOST

	func setLobbyData(lobby: int, key: String, value: String) -> bool:
		data.get_or_add(lobby, {})[key] = value
		return true

	func getLobbyData(lobby: int, key: String) -> String:
		return str(data.get(lobby, {}).get(key, ""))

	func requestLobbyData(lobby: int) -> bool:
		done.append(["ask", lobby])
		return true

	func getNumLobbyMembers(_lobby: int) -> int:
		return 3

	## Steam says 0 for a member it does not know any more.
	func getLobbyMemberByIndex(_lobby: int, index: int) -> int:
		return [HOST, MEMBER, 0][index]

	func hasFriend(id: int, _flags: int) -> bool:
		return friends.has(id)

	func getFriendCount(_flags: int) -> int:
		return friends.size()

	func getFriendByIndex(index: int, _flags: int) -> int:
		return friends.keys()[index]

	func getFriendPersonaName(id: int) -> String:
		return friends.get(id, "")

	func getFriendPersonaState(id: int) -> int:
		return 0 if friends[id] == "Offline" else 1

	func getFriendGamePlayed(id: int) -> Dictionary:
		return played.get(id, {})

	func inviteUserToLobby(lobby: int, id: int) -> bool:
		done.append(["invite", lobby, id])
		return true

	func count(what: String) -> int:
		return done.filter(func(entry: Array) -> bool: return entry[0] == what).size()


class DoublePeer extends OfflineMultiplayerPeer:
	var server_relay: bool = false
	var fails: bool = false
	var goes_to: int = 0
	var is_open: bool = false
	## Who Steam says the machines are. 0 is whoever calls in a test.
	var ids: Dictionary[int, int] = {0: STRANGER, 2: FRIEND, 3: MEMBER, 4: STRANGER}

	func create_host(_port: int) -> Error:
		is_open = not fails
		return FAILED if fails else OK

	func create_client(steam_id: int, _port: int) -> Error:
		goes_to = steam_id
		return FAILED if fails else OK

	func get_steam_id_for_peer_id(id: int) -> int:
		return ids.get(id, 0)


var t: TestRunner
var player: Player
var shell: GameShell
var steam: Double
var said: Array[String] = []


func _init(runner: TestRunner) -> void:
	t = runner
	player = t.player


func run() -> void:
	shell = player.get_parent() as GameShell
	(shell.get_node("StartMenu") as StartMenu).visible = false
	await t.place(TestRunner.OPEN_GROUND)
	player.inventory.message.connect(_on_message)
	_test_without()
	_start()
	_test_starting()
	_test_opening()
	_test_refused()
	_test_joining()
	await _test_friends_games()
	_test_accepting()
	player.inventory.message.disconnect(_on_message)
	SteamLink.current.free()
	SteamLink.stand_in = null
	GameSettings.use_defaults(shell.get_tree())
	await t.step(2)


func _on_message(text: String) -> void:
	said.append(text)


func _last() -> String:
	return said.back() if not said.is_empty() else ""


func _labels(view: MenuView) -> Array:
	return view.entries.map(func(entry: MenuView.Entry) -> String: return entry.label)


func _escape() -> EscapeMenu:
	return shell.get_node("EscapeMenu") as EscapeMenu


func _press(view: MenuView, label: String) -> void:
	var index: int = _labels(view).find(label)
	if index < 0:
		t.check("there is a button %s" % label, false, _labels(view))
	else:
		(view.entries[index].action as Callable).call()


func _test_without() -> void:
	t.check("without Steam there is none to start", not SteamLink.is_there() and SteamLink.start(shell.get_tree()) == null, SteamLink.current)
	t.check("and no way to a game there", NetSession.join(shell, "steam:%d" % LOBBY) == "Steam does not run" and NetSession.current == null, NetSession.current)
	steam = Double.new()
	steam.runs = false
	SteamLink.stand_in = steam
	_escape().open()
	t.check("the menu offers it only while Steam runs", not "Open on Steam" in _labels(_escape()._view), _labels(_escape()._view))
	steam.runs = true
	steam.starts = false
	_escape()._show_entries()
	_press(_escape()._view, "Open on Steam")
	t.check("Steam that refuses is told", "Steam does not let this game in" in _labels(_escape()._view) and SteamLink.current == null, _labels(_escape()._view))
	_escape().close()


func _start() -> void:
	steam.starts = true
	steam.done.clear()


func _test_starting() -> void:
	var start: StartMenu = shell.get_node("StartMenu") as StartMenu
	GameSettings.player_name = NetSession.DEFAULT_NAME
	start.open()
	t.check("the title does not start Steam", SteamLink.current == null, steam.done)
	start.open_join()
	t.check("looking for friends does", SteamLink.current != null and steam.done[0] == ["init", SteamLink.APP_ID, false], steam.done)
	t.check("who has no name yet has Steam's", GameSettings.player_name == "Nia of Steam a", GameSettings.player_name)
	t.check("the page says it looks there", "Looking for friends on Steam" in _labels(start._view) and SteamLink.current.is_looking, _labels(start._view))
	start._show_title()
	t.check("leaving the page ends it", not SteamLink.current.is_looking, SteamLink.current.is_looking)
	start.visible = false
	ClassSelect.set_controls(player, null, true)
	SteamLink.start(shell.get_tree())
	t.check("it starts only once", steam.count("init") == 1, steam.done)
	SteamLink.current._process(0.01)
	t.check("it listens every frame", steam.count("callbacks") == 1, steam.done)


func _test_opening() -> void:
	var menu: EscapeMenu = _escape()
	menu.open()
	_press(menu._view, "Open on Steam")
	t.check("a lobby for friends is asked for", steam.done.back() == ["create", 1, 6] and NetSession.current == null, steam.done)
	t.check("once at a time", SteamLink.current.open(shell) == "Steam is still busy" and steam.count("create") == 1, steam.count("create"))
	steam.lobby_joined.emit(LOBBY, 0, false, 1)
	t.check("being let into the own lobby is no joining", steam.count("leave") == 0 and NetSession.current == null, steam.done)
	steam.lobby_created.emit(1, LOBBY)
	var session: NetSession = NetSession.current
	t.check("the lobby opens the game", session != null and session.is_hosting and session.lobby == LOBBY and session._link != null, session)
	if session == null:
		return
	t.check("through Steam, with guests hearing each other", session.multiplayer.multiplayer_peer == steam.peer and steam.peer.is_open and steam.peer.server_relay, steam.peer)
	t.check("without asking the router or calling out", session.router == null and session.find_children("*", "LanFinder", false, false).is_empty(), session.get_children())
	t.check("friends read whose it is", steam.data[LOBBY].get("game") == "glably" and steam.data[LOBBY].get("name") == GameSettings.player_name and steam.data[LOBBY].get("players") == "1", steam.data)
	var guest: NetSession.Guest = NetSession.Guest.new()
	session.guests[9] = guest
	session.changed.emit()
	t.check("and how many are in it", steam.data[LOBBY]["players"] == "2", steam.data)
	session.guests.clear()
	t.check("it is said", _last() == "Open to your friends on Steam", _last())

	var link: SteamLink = SteamLink.current
	t.check("a friend may come in", link.knows(LOBBY, steam.peer, 2), "")
	t.check("and who is in the lobby", link.knows(LOBBY, steam.peer, 3), "")
	t.check("a stranger may not", not link.knows(LOBBY, steam.peer, 4), "")
	t.check("nor someone Steam does not name", not link.knows(LOBBY, steam.peer, 5), "")
	session._greet(NetSession.greeting())
	t.check("the host turns a stranger away", session._accepted.is_empty() and session._cut_off_at.has(0), session._accepted)
	steam.peer.ids[0] = FRIEND
	session._greet(NetSession.greeting())
	t.check("and lets a friend in", session._accepted.has(0), session._accepted)
	session._accepted.clear()
	session._cut_off_at.clear()

	t.check("the open game can be closed and friends invited", _labels(menu._view).slice(3, 5) == ["Invite", "Close to friends"], _labels(menu._view))
	_press(menu._view, "Invite")
	t.check("the friends online are listed by name", _labels(menu._view) == ["anna", "Friend %d" % ((FRIEND + 30) % 10000), "Zoe", "Back"], _labels(menu._view))
	_press(menu._view, "Zoe")
	t.check("one is asked to come", ["invite", LOBBY, FRIEND] in steam.done and steam.count("invite") == 1, steam.done)
	t.check("which is shown", "Zoe: invited" in _labels(menu._view), _labels(menu._view))
	var escape: InputEventAction = InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	menu._unhandled_input(escape)
	t.check("Escape goes back to the menu", menu.visible and "Invite" in _labels(menu._view), _labels(menu._view))
	_press(menu._view, "Close to friends")
	t.check("closing the game leaves the lobby", NetSession.current == null and ["leave", LOBBY] in steam.done and link.asked.is_empty(), steam.done)
	t.check("the player plays on", shell.get_player() == player and player.input_source != null and not menu.visible, "")


func _test_refused() -> void:
	var link: SteamLink = SteamLink.current
	steam.done.clear()
	link.open(shell)
	steam.lobby_created.emit(2, 0)
	t.check("no lobby, no game", NetSession.current == null and _last() == "Steam opens no game now", _last())
	link.open(shell)
	link._process(SteamLink.PATIENCE + 0.1)
	t.check("Steam has some time to answer", NetSession.current == null and _last() == "Steam does not answer", _last())
	steam.lobby_created.emit(1, LOBBY)
	t.check("a lobby that comes too late is left", NetSession.current == null and steam.done.back() == ["leave", LOBBY], steam.done)
	link.open(shell)
	steam.refuses_peer = true
	steam.lobby_created.emit(1, LOBBY)
	steam.refuses_peer = false
	t.check("so is one that nobody can reach", NetSession.current == null and steam.done.back() == ["leave", LOBBY], steam.done)
	link.open(shell)
	var other: NetSession = NetSession.host(shell, OfflineMultiplayerPeer.new())
	steam.lobby_created.emit(1, LOBBY)
	t.check("and one for a game opened otherwise meanwhile", NetSession.current == other and other.lobby == 0 and steam.done.back() == ["leave", LOBBY], steam.done)
	other.close()


func _test_joining() -> void:
	var link: SteamLink = SteamLink.current
	steam.done.clear()
	for nonsense: String in ["steam:", "steam:abc", "steam:-5"]:
		t.check("%s is no address" % nonsense, NetSession.join(shell, nonsense) == "That is no address" and steam.done.is_empty(), steam.done)
	t.check("a lobby is an address", NetSession.join(shell, " steam:%d " % LOBBY).is_empty() and steam.done == [["join", LOBBY]], steam.done)
	steam.lobby_joined.emit(LOBBY, 0, false, 4)
	t.check("a full one is told", NetSession.current == null and _last() == "That game is full or over", _last())
	NetSession.join(shell, "steam:%d" % OTHERS_LOBBY)
	steam.lobby_joined.emit(OTHERS_LOBBY, 0, false, 1)
	t.check("a lobby of another game is left", NetSession.current == null and steam.done.back() == ["leave", OTHERS_LOBBY], steam.done)
	steam.lobby_joined.emit(LOBBY, 0, false, 1)
	t.check("and one nobody wished for", NetSession.current == null and steam.done.back() == ["leave", LOBBY], steam.done)

	NetSession.join(shell, "steam:%d" % LOBBY)
	steam.lobby_joined.emit(OTHERS_LOBBY, 0, false, 1)
	t.check("so is one that comes in place of the wished one", NetSession.current == null and steam.done.back() == ["leave", OTHERS_LOBBY], steam.done)
	steam.lobby_joined.emit(LOBBY, 0, false, 1)
	var session: NetSession = NetSession.current
	t.check("the lobby's owner is asked to let one in", session != null and not session.is_hosting and steam.peer.goes_to == HOST and steam.peer.server_relay, session)
	if session == null:
		return
	t.check("and nobody else may connect", steam.peer.refuse_new_connections, "")
	t.check("with more patience than over an address", session.patience == SteamLink.PATIENCE and session.lobby == LOBBY, session.patience)
	session._physics_process(NetSession.PATIENCE + 0.5)
	t.check("it waits on", NetSession.current == session, NetSession.current)
	session._physics_process(SteamLink.PATIENCE)
	t.check("but not for ever", NetSession.current == null and _last() == NetSession.NO_ANSWER and steam.done.back() == ["leave", LOBBY], [_last(), steam.done])

	# From a game of one's own to a friend's: the old lobby is left, the new one kept.
	link.open(shell)
	steam.lobby_created.emit(1, OTHERS_LOBBY)
	steam.done.clear()
	NetSession.join(shell, "steam:%d" % LOBBY)
	steam.lobby_joined.emit(LOBBY, 0, false, 1)
	t.check("going from an own game to a friend's leaves only the own", NetSession.current != null and NetSession.current.lobby == LOBBY and steam.done == [["join", LOBBY], ["leave", OTHERS_LOBBY]], steam.done)
	NetSession.current.close()


func _test_friends_games() -> void:
	var start: StartMenu = shell.get_node("StartMenu") as StartMenu
	var link: SteamLink = SteamLink.current
	steam.data = {LOBBY: {"game": "glably", "name": "Zoe\n{jump}", "players": "99999"}, OTHERS_LOBBY: {"game": "other", "name": "Nobody"}}
	steam.played = {FRIEND: {"id": SteamLink.APP_ID, "lobby": LOBBY}, FRIEND + 10: {"id": SteamLink.APP_ID, "lobby": OTHERS_LOBBY}, FRIEND + 20: {"id": 12345, "lobby": 5}, FRIEND + 30: {"id": SteamLink.APP_ID, "lobby": 0}}
	start.open()
	start.open_join()
	steam.done.clear()
	link._process(0.01)
	t.check("friends' lobbies are asked about, those of other games not", steam.count("ask") == 2 and ["ask", LOBBY] in steam.done and ["ask", OTHERS_LOBBY] in steam.done, steam.done)
	steam.lobby_data_update.emit(true, LOBBY, LOBBY)
	steam.lobby_data_update.emit(true, OTHERS_LOBBY, OTHERS_LOBBY)
	var found: Array = _labels(start._view).filter(func(label: String) -> bool: return "on Steam" in label)
	t.check("only Glably's is listed, with a name that can be shown", found.size() == 1 and str(found[0]).begins_with("Zoe") and "\n" not in str(found[0]) and str(found[0]).ends_with("on Steam, 99 of 6"), found)
	start.join(link.games[LOBBY].address)
	t.check("it leads there, once a character is played", start._bound_for == "steam:%d" % LOBBY, start._bound_for)
	shell.get_slots().visible = false
	await t.step(1)
	start.open()
	start.open_join()
	steam.played = {}
	link._process(SteamLink.LOOK_TIME + 0.1)
	t.check("a game nobody plays any more is off the list", link.games.is_empty() and "Looking for friends on Steam" in _labels(start._view), _labels(start._view))
	start._show_title()
	start.visible = false
	ClassSelect.set_controls(player, null, true)
	steam.lobby_data_update.emit(true, LOBBY, LOBBY)
	t.check("nobody looks, nothing is listed", link.games.is_empty(), link.games)
	steam.lobby_invite.emit(FRIEND, LOBBY, SteamLink.APP_ID)
	t.check("an invitation is told", _last() == "Zoe invites you: Main menu, Join", _last())
	link.is_looking = true
	steam.done.clear()
	link._process(0.01)
	steam.lobby_data_update.emit(true, LOBBY, LOBBY)
	t.check("and its game is listed", steam.count("ask") == 1 and link.games.has(LOBBY), [steam.done, link.games])
	steam.lobby_data_update.emit(false, LOBBY, LOBBY)
	link._process(SteamLink.LOOK_TIME + 0.1)
	t.check("until it is gone", link.games.is_empty() and steam.count("ask") == 1, [steam.done, link.games])
	for index: int in SteamLink.MAX_GAMES + 5:
		steam.data[1000 + index] = {"game": "glably", "name": "N%d" % index, "players": "x"}
		steam.lobby_data_update.emit(true, 1000 + index, 0)
	t.check("the list has an end", link.games.size() == SteamLink.MAX_GAMES and link.games[1000].players == 1, link.games.size())
	link.games.clear()
	link.is_looking = false


func _test_accepting() -> void:
	var start: StartMenu = shell.get_node("StartMenu") as StartMenu
	var slots: CharacterSlots = shell.get_slots()
	var active: int = slots.active
	steam.data = {LOBBY: {"game": "glably", "name": "Zoe", "players": "1"}}
	steam.done.clear()
	slots.active = -1
	steam.join_requested.emit(LOBBY, FRIEND)
	t.check("accepting while a character is chosen waits for it", start._bound_for == "steam:%d" % LOBBY and steam.done.is_empty(), start._bound_for)
	start._bound_for = ""
	slots.active = 0
	steam.join_requested.emit(LOBBY, FRIEND)
	t.check("in the middle of a game it goes there", steam.done == [["join", LOBBY]], steam.done)
	steam.lobby_joined.emit(LOBBY, 0, false, 1)
	t.check("with the character played", NetSession.current != null and not NetSession.current.is_hosting, NetSession.current)
	steam.done.clear()
	steam.join_requested.emit(OTHERS_LOBBY, FRIEND)
	t.check("but not out of another game with friends", steam.done.is_empty() and _last() == "Not now: Main menu, Join", _last())
	NetSession.current.close()
	slots.active = active
	player.is_gone = true
	steam.done.clear()
	steam.join_requested.emit(LOBBY, FRIEND)
	t.check("nor for someone who is gone", steam.done.is_empty(), steam.done)
	player.is_gone = false

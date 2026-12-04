class_name Party
extends Node
## Going from map to map together, beside the [NetSession] (its child "Party"). Using a portal says that one is
## ready, walking away from it takes that back. Once everyone who lives is ready, all go: the host draws the run's
## seed, everyone saves, and in the next map they come in like any newcomer (see [method NetSession.set_out]). The
## dark between the maps stays until the slowest is there. A warp stone opens a portal home for all. When nobody
## lives any more, all go home, where those without a character choose one.
##
## The host counts. The others ask it, and are told how many are ready.

## Seconds the dark waits for slow machines.
const GATHER_TIME: float = 30.0
## Metres beyond a portal's reach at which one is not ready any more. Others are seen a little late.
const SLACK: float = 2.0
## Seconds after the last one is gone until all go home.
const MOURNING: float = 6.0
## Written above a portal home.
const HOME_TEXT: String = "Glably's Estate"
## How far from whoever uses a warp stone its portal opens.
const PORTAL_DISTANCE: float = 2.5

var session: NetSession

## What stands above the portal most are ready at, how many that are, and how many it takes. Empty: nobody is ready.
var goal: String = ""
var ready_count: int = 0
var needed: int = 0
## Between two maps, or already there with others still on their way: the screen stays dark.
var waits: bool = false

## For the host: the portal each one is ready at, by their id. It may be gone.
var _ready_at: Dictionary[int, Variant] = {}
## For a guest: where the party went while this machine was still between two maps.
var _bound_for: Dictionary = {}
var _waited: float = 0.0
var _all_gone_for: float = 0.0


## Returns true while the dark between two maps waits for others.
static func is_waiting() -> bool:
	return NetSession.current != null and NetSession.current.party != null and NetSession.current.party.waits


## The own player uses a portal.
func use(door: TeleportDoor) -> void:
	if session.is_hosting:
		be_ready(NetSession.HOST_ID, door)
	else:
		WorldLink.ask(door, &"ready")


## For the host: someone is ready to go through a portal.
func be_ready(id: int, door: TeleportDoor) -> void:
	_ready_at[id] = door
	_count()


## The own player has used a warp stone: a portal opens beside it for everyone. A host without friends just goes.
func warp(map: String) -> void:
	if not session.is_hosting:
		WorldLink.ask(null, &"portal", [map])
	elif session.holds_map():
		open_portal(session.player_of(NetSession.HOST_ID), map)
	else:
		travel(map)


## For the host: opens a portal home beside someone.
func open_portal(by: Player, map: String) -> void:
	if map == session.home():
		TeleportDoor.open_beside(by, by.get_parent(), by.movement.motor.facing, PORTAL_DISTANCE, map, HOME_TEXT)


## For the host: everyone goes to a map.
func travel(map: String) -> void:
	if Travel.is_going():
		return
	session.trip += 1
	var data: Dictionary = {"map": map, "trip": session.trip, "seed": maxi(randi(), 1), "players": session.everyone().size()}
	for id: int in session.everyone():
		if id != NetSession.HOST_ID:
			session.post(id, &"_depart", [data], true, self)
	_set_out(data)


@rpc("authority", "reliable")
func _depart(data: Dictionary) -> void:
	# Not asked in yet, or nonsense: the host's next word will do.
	if NetSession.is_guest() and NetSession.is_map(str(data.get("map", ""))):
		_bound_for = data


func _set_out(data: Dictionary) -> void:
	_bound_for = {}
	_ready_at.clear()
	_show("", 0, 0)
	_waited = 0.0
	waits = NetCheck.whole(data.get("players")) > 1
	session.set_out(data)


func _physics_process(delta: float) -> void:
	if waits:
		_wait(delta)
	if not session.is_in_map() or Travel.is_going():
		return
	if not _bound_for.is_empty():
		_set_out(_bound_for)
	elif session.is_hosting:
		_count()
		_watch_over(delta)


## Until all are there, or it took too long.
func _wait(delta: float) -> void:
	_waited += delta
	if not session.is_hosting:
		# The host says when; this is only for the worst.
		waits = _waited < GATHER_TIME * 2.0
	elif session.is_complete() or _waited >= GATHER_TIME:
		waits = false
		session.post_all(&"_begin", [], self)


@rpc("authority", "reliable")
func _begin() -> void:
	waits = false


## For the host: what someone who has just come in should know.
func greet(id: int) -> void:
	if not waits:
		session.post(id, &"_begin", [], true, self)
	session.post(id, &"_take_ready", [goal, ready_count, needed], true, self)


## Looks who is still at their portal, and goes once all who must be are at the same one. Whoever is gone for good
## comes along without being asked, except at home, where they choose a character first.
func _count() -> void:
	var counts: Dictionary[TeleportDoor, int] = {}
	var must: int = 0
	for id: int in session.everyone():
		var player: Player = session.player_of(id)
		if player == null or not player.is_gone or session.is_home():
			must += 1
		var door: Variant = _ready_at.get(id)
		if player == null or player.is_downed() or not is_instance_valid(door) or not _is_at(player, door as TeleportDoor):
			_ready_at.erase(id)
		else:
			counts[door as TeleportDoor] = counts.get(door as TeleportDoor, 0) + 1
	var most: TeleportDoor = null
	for door: TeleportDoor in counts:
		if most == null or counts[door] > counts[most]:
			most = door
	if most != null and counts[most] >= must:
		travel(most.destination)
		return
	var text: String = most.sign_text if most != null else ""
	var count: int = counts[most] if most != null else 0
	if text != goal or count != ready_count or (most != null and must != needed):
		_show(text, count, must)
		session.post_all(&"_take_ready", [text, count, must], self)


static func _is_at(player: Player, door: TeleportDoor) -> bool:
	return player.global_position.distance_to(door.global_position) <= door.reach + SLACK


@rpc("authority", "reliable")
func _take_ready(text: String, count: int, must: int) -> void:
	if NetSession.is_guest():
		_show(text.left(40), count, must)


func _show(text: String, count: int, must: int) -> void:
	goal = text
	ready_count = count
	needed = must


## For the host: nobody lives any more, so all go home after a moment.
func _watch_over(delta: float) -> void:
	var ids: Array[int] = session.everyone()
	var all_gone: bool = ids.size() > 1 and not session.is_home() and ids.all(func(id: int) -> bool:
		return session.player_of(id) != null and session.player_of(id).is_gone)
	_all_gone_for = _all_gone_for + delta if all_gone else 0.0
	if _all_gone_for >= MOURNING:
		_all_gone_for = 0.0
		travel(session.home())

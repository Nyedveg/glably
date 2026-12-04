class_name Talk
extends Node
## What friends say to each other, beside the [NetSession] (its child "Talk"): lines of chat, pings that show the
## others something for a few seconds, and the messages of a trade between two machines (see [RemoteTrade]). Lines
## stay here, so that they outlast a map. Nothing of the first two touches the simulation. Everything that arrives
## is checked; who says too much at once is not heard.

## Letters a line may have, and lines kept.
const MAX_TEXT: int = 80
const MAX_LINES: int = 50
const PING_TIME: float = 5.0
## So many lines and pings of one player are heard in so many seconds.
const BURST: int = 8
const BURST_TIME: float = 4.0
const LINE_SOUND: ChipSound = preload("res://resources/sounds/menu_move.tres")
const PING_SOUND: ChipSound = preload("res://resources/sounds/token.tres")
const PING_PITCH: float = 1.5


## Something said, or with nobody's name something that happened.
class Line extends RefCounted:
	var who: String = ""
	var text: String = ""
	## On the clock of [member NetSession.time].
	var at: float = 0.0


## A player shows everyone a spot, an item on the ground or an enemy.
class Ping extends RefCounted:
	var who: String = ""
	var spot: Vector3 = Vector3.ZERO
	## What is shown there, which it follows, or null. May be gone, which looks like null.
	var target: Variant = null
	var follows: bool = false
	var until: float = 0.0

	## Where it is now.
	func place() -> Vector3:
		return (target as Node3D).get_global_transform_interpolated().origin if is_instance_valid(target) else spot

	## Returns true once its time is over, or what it shows was taken or has fallen.
	func is_over(now: float) -> bool:
		if now >= until or not follows:
			return now >= until
		return not is_instance_valid(target) or (target is WorldItem and not (target as WorldItem).is_in_group(WorldItem.GROUP)) or (target is Enemy and (target as Enemy).is_down())


var session: NetSession
## The newest last.
var lines: Array[Line] = []
## By the id of the player, who has one at a time.
var pings: Dictionary[int, Ping] = {}

## When each player was heard last, up to [constant BURST] times.
var _heard: Dictionary[int, Array] = {}


## What is said in the game with friends, or null.
static func current() -> Talk:
	return NetSession.current.talk if NetSession.current != null and NetSession.is_shared() else null


## The pings to be seen now. None alone.
static func shown() -> Array[Ping]:
	return current().pings.values() if current() != null else ([] as Array[Ping])


func _physics_process(_delta: float) -> void:
	for id: int in pings.keys():
		if pings[id].is_over(session.time):
			pings.erase(id)


## The own player says something to everyone.
func say(text: String) -> void:
	text = PixelFont.readable(text, MAX_TEXT).strip_edges()
	if text.is_empty():
		return
	if not _may(multiplayer.get_unique_id()):
		note("Not so fast")
		return
	_add(GameSettings.player_name, text)
	session.post_all(&"_take_line", [text], self)


## Something that happened, for the own player alone.
func note(text: String) -> void:
	_add("", text)


## The own player shows everyone a spot, or with [param target] an item on the ground or an enemy.
func ping(spot: Vector3, target: Node3D = null) -> void:
	if _may(multiplayer.get_unique_id()):
		_show(multiplayer.get_unique_id(), GameSettings.player_name, spot, target)
		session.post_all(&"_take_ping", [spot, session.world.ref(target) if session.world != null else ""], self)


## Sends a message of a trade to whoever plays [param to].
func tell_trade(to: Player, kind: StringName, args: Array = []) -> void:
	if session.id_of(to) != 0:
		session.post(session.id_of(to), &"_take_trade", [String(kind), args], true, self)


@rpc("any_peer", "reliable")
func _take_line(text: String) -> void:
	var guest: NetSession.Guest = session.guests.get(multiplayer.get_remote_sender_id())
	var said: String = PixelFont.readable(text.left(MAX_TEXT), MAX_TEXT).strip_edges()
	if guest != null and not said.is_empty() and _may(guest.id):
		_add(guest.username, said)


@rpc("any_peer", "reliable")
func _take_ping(spot: Vector3, known_as: String) -> void:
	var guest: NetSession.Guest = session.guests.get(multiplayer.get_remote_sender_id())
	if guest == null or not spot.is_finite() or spot.length() > WorldLink.FARTHEST or not _may(guest.id):
		return
	var target: Node = session.world.thing(known_as) if session.world != null else null
	_show(guest.id, guest.username, spot, target as Node3D if target is WorldItem or target is Enemy else null)


@rpc("any_peer", "reliable")
func _take_trade(kind: String, args: Array) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	var by: Player = session.player_of(id) if session.guests.has(id) else null
	var own: Player = session.player_of(multiplayer.get_unique_id())
	if by != null and own != null:
		own.trading.hear(by, StringName(kind), args)
	elif session.guests.has(id) and kind == "swap":
		# Nobody is here to swap with, and the other one waits for an answer.
		session.post(id, &"_take_trade", ["no", [false]], true, self)


func _add(who: String, text: String) -> void:
	var line: Line = Line.new()
	line.who = who
	line.text = text
	line.at = session.time
	lines.append(line)
	if lines.size() > MAX_LINES:
		lines.pop_front()
	LINE_SOUND.play_flat(self)


func _show(id: int, who: String, spot: Vector3, target: Node3D) -> void:
	var shown_ping: Ping = Ping.new()
	shown_ping.who = who
	shown_ping.spot = spot
	shown_ping.target = target
	shown_ping.follows = target != null
	shown_ping.until = session.time + PING_TIME
	pings[id] = shown_ping
	PING_SOUND.play_flat(self, PING_PITCH)


func _may(id: int) -> bool:
	var times: Array = _heard.get_or_add(id, [])
	if times.size() >= BURST and session.time - (times[0] as float) < BURST_TIME:
		return false
	times.append(session.time)
	if times.size() > BURST:
		times.pop_front()
	return true

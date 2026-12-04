class_name Trading
extends Node
## Asking for trades and taking part in one. The trade itself is a [TradeSession], shared by both sides. With a friend
## on another machine the questions and answers are messages ([method hear]), and each machine has its [RemoteTrade].

## Started, or ended (null).
signal session_changed(session: TradeSession)
## Someone wants to trade.
signal asked(by: Player)

## More messages than this in one tick are dropped.
const MAX_HEARD: int = 64

@export var player: Player
## Seconds a question waits for an answer.
@export var question_time: float = 10.0
## Seconds more for an answer from another machine, which may be late.
@export var answer_time: float = 3.0

## The trade going on, or null.
var session: TradeSession
## Who wants to trade, or null.
var asked_by: Player

var _asked_left: float = 0.0
var _commands: Array[TradeCommand] = []
## The friend on another machine who was asked, or null. May have left.
var _waits_for: Variant = null
var _waits_left: float = 0.0
## What other machines said, each [who, kind, arguments].
var _heard: Array[Array] = []


## Whoever leaves the game leaves the trade.
func _exit_tree() -> void:
	cancel()


## Processes one tick. Call after [Interactor].
func step(frame: InputFrame, delta: float) -> void:
	_asked_left = maxf(_asked_left - delta, 0.0)
	if _asked_left <= 0.0 or not is_instance_valid(asked_by):
		asked_by = null
	var commands: Array[TradeCommand] = _commands
	_commands = []
	for command: TradeCommand in commands:
		if session != null:
			session.apply(player, command)
	if frame.is_pressed(InputActions.TRADE):
		var other: Player = player.interactor.partner()
		if other != null:
			ask(other)
	if session != null and session.side_of(player) == 0:
		session.step(delta)


## Reads what friends on other machines said about trades. Call once a tick before anything else, also while down.
func listen(delta: float) -> void:
	_waits_left -= delta
	if _waits_left <= 0.0:
		_waits_for = null
	var heard: Array[Array] = _heard
	_heard = []
	for message: Array in heard:
		if is_instance_valid(message[0]) and Talk.current() != null:
			_take(message[0] as Player, message[1] as StringName, message[2] as Array)


## A friend on another machine says something about a trade. Read in the next tick.
func hear(by: Player, kind: StringName, args: Array) -> void:
	if _heard.size() < MAX_HEARD:
		_heard.append([by, kind, args])


## Items a trade with another machine has taken out of the bag for the moment, with their cells.
func held() -> Dictionary[ItemInstance, Vector2i]:
	return (session as RemoteTrade).held if session is RemoteTrade else ({} as Dictionary[ItemInstance, Vector2i])


## Asks for a change of the trade. Applied in the next tick.
func queue(command: TradeCommand) -> void:
	if command != null and _commands.size() < Player.MAX_COMMANDS:
		_commands.append(command)


## Asks another player to trade, or agrees if that player has asked.
func ask(other: Player) -> void:
	if session != null or other == player:
		return
	if other.mirror != null:
		_ask_friend(other)
		return
	if other.trading.session != null:
		player.inventory.message.emit("%s is trading already" % other.username)
	elif asked_by == other:
		var fresh: TradeSession = TradeSession.new(player, other)
		_begin(fresh)
		other.trading._begin(fresh)
	elif other.trading.asked_by != player:
		other.trading._be_asked(player)
		player.inventory.message.emit("You ask %s to trade" % other.username)


## Returns true if an item of the own bag is offered.
func is_offering(item: ItemInstance) -> bool:
	return session != null and session.offers[session.side_of(player)].find(item.uid) == item


## Ends the trade and forgets questions, e.g. on respawn.
func cancel() -> void:
	asked_by = null
	_waits_for = null
	_commands = []
	if session != null:
		session.end(false)


## The same for a friend on another machine.
func _ask_friend(friend: Player) -> void:
	if Talk.current() == null:
		return
	if asked_by == friend:
		_begin_with(friend)
	elif not _waits_on(friend):
		_waits_for = friend
		_waits_left = question_time + answer_time
		Talk.current().tell_trade(friend, &"ask")
		player.inventory.message.emit("You ask %s to trade" % friend.username)


func _waits_on(friend: Player) -> bool:
	return is_instance_valid(_waits_for) and _waits_for == friend


## Agrees, and begins.
func _begin_with(friend: Player) -> void:
	Talk.current().tell_trade(friend, &"begin")
	_begin_remote(friend)


func _begin_remote(friend: Player) -> void:
	_waits_for = null
	var leaves: Callable = _on_friend_leaves.bind(friend)
	if not friend.tree_exiting.is_connected(leaves):
		friend.tree_exiting.connect(leaves)
	_begin(RemoteTrade.new(player, friend, Talk.current()))


func _on_friend_leaves(friend: Player) -> void:
	var remote: RemoteTrade = session as RemoteTrade
	if remote != null and remote.sides[1] == friend:
		remote.break_off()


func _take(by: Player, kind: StringName, args: Array) -> void:
	var remote: RemoteTrade = session as RemoteTrade
	var is_ours: bool = remote != null and remote.sides[1] == by
	match kind:
		&"ask" when is_ours:
			pass
		&"ask" when session != null or player.is_downed():
			Talk.current().tell_trade(by, &"busy")
		&"ask" when _waits_on(by):
			# Both asked at once.
			_begin_with(by)
		&"ask" when asked_by != by:
			_be_asked(by)
		&"begin" when is_ours:
			pass
		&"begin" when _waits_on(by) and session == null and not player.is_downed():
			_begin_remote(by)
		&"begin":
			Talk.current().tell_trade(by, &"end")
		&"busy" when _waits_on(by):
			_waits_for = null
			player.inventory.message.emit("%s cannot trade now" % by.username)
		&"swap" when not is_ours:
			Talk.current().tell_trade(by, &"no", [false])
		_ when is_ours:
			remote.take(kind, args)


func _be_asked(by: Player) -> void:
	asked_by = by
	_asked_left = question_time
	player.inventory.message.emit("%s wants to trade" % by.username)
	asked.emit(by)


func _begin(fresh: TradeSession) -> void:
	asked_by = null
	_commands = []
	session = fresh
	session.ended.connect(_on_ended)
	session_changed.emit(session)


func _on_ended(is_done: bool) -> void:
	player.inventory.message.emit("Traded" if is_done else "Trade ended")
	session = null
	session_changed.emit(null)

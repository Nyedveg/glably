class_name Trading
extends Node
## Asking for trades and taking part in one. The trade itself is a [TradeSession], shared by both sides.

## Started, or ended (null).
signal session_changed(session: TradeSession)
## Someone wants to trade.
signal asked(by: Player)

@export var player: Player
## Seconds a question waits for an answer.
@export var question_time: float = 10.0

## The trade going on, or null.
var session: TradeSession
## Who wants to trade, or null.
var asked_by: Player

var _asked_left: float = 0.0
var _commands: Array[TradeCommand] = []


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


## Asks for a change of the trade. Applied in the next tick.
func queue(command: TradeCommand) -> void:
	if command != null and _commands.size() < Player.MAX_COMMANDS:
		_commands.append(command)


## Asks another player to trade, or agrees if that player has asked.
func ask(other: Player) -> void:
	if session != null or other == player:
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
	_commands = []
	if session != null:
		session.end(false)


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

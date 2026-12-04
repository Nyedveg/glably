class_name TradeSession
extends RefCounted
## A trade between two players. Offered items stay in the bag of their owner until both have accepted
## the same offers; then everything changes hands at once, or nothing does. Between two machines it is a
## [RemoteTrade].

signal changed
## Over, with or without a swap.
signal ended(is_done: bool)

## Cells each side can offer.
const OFFER_SIZE: Vector2i = Vector2i(6, 3)
## Seconds after a change until anyone can accept, so that nobody accepts something they have not seen.
const LOCK_TIME: float = 1.0
## Further apart than this, the trade ends.
const MAX_DISTANCE: float = 4.0

var sides: Array[Player] = []
var offers: Array[InventoryGrid] = []
var accepted: Array[bool] = [false, false]
## Seconds until accepting is possible.
var lock_left: float = 0.0
## Counts changes of the offers. An acceptance is only good for the one it was decided on.
var revision: int = 0
var is_over: bool = false

## Amount of each offered item when it was last looked at, by its id.
var _contents: Dictionary[int, int] = {}


func _init(first: Player, second: Player) -> void:
	sides = [first, second]
	offers = [InventoryGrid.new(OFFER_SIZE), InventoryGrid.new(OFFER_SIZE)]


## Returns the number of a player's side, or -1.
func side_of(player: Player) -> int:
	return sides.find(player)


## Returns the other player.
func partner_of(player: Player) -> Player:
	return sides[1 - side_of(player)]


## Performs a command of one side. Anything that makes no sense is ignored.
func apply(player: Player, command: TradeCommand) -> void:
	var side: int = side_of(player)
	if is_over or side < 0:
		return
	match command.type:
		TradeCommand.Type.OFFER:
			var item: ItemInstance = player.inventory.bag.find(command.uid)
			if item != null and offers[side].add(item):
				_contents[item.uid] = _contents_of(item)
				_note_change()
		TradeCommand.Type.TAKE_BACK:
			var item: ItemInstance = offers[side].find(command.uid)
			if item != null and offers[side].remove(item):
				_note_change()
		TradeCommand.Type.ACCEPT:
			_accept(side, command.revision)
		TradeCommand.Type.RECONSIDER:
			if accepted[side]:
				accepted[side] = false
				changed.emit()
		TradeCommand.Type.CANCEL:
			end(false)


## Processes one tick. Called once, by the first side.
func step(delta: float) -> void:
	if is_over:
		return
	lock_left = maxf(lock_left - delta, 0.0)
	if sides[0].global_position.distance_to(sides[1].global_position) > MAX_DISTANCE:
		end(false)
		return
	_check_items()
	if accepted[0] and accepted[1]:
		_finish()


## Ends the trade for both.
func end(is_done: bool) -> void:
	if is_over:
		return
	is_over = true
	ended.emit(is_done)


## Returns true if someone could accept now.
func can_accept() -> bool:
	return not is_over and lock_left <= 0.0 and not (offers[0].items().is_empty() and offers[1].items().is_empty())


func _accept(side: int, seen_revision: int) -> void:
	_check_items()
	if seen_revision != revision or not can_accept() or accepted[side]:
		return
	accepted[side] = true
	changed.emit()


func _contents_of(item: ItemInstance) -> int:
	return item.count


## Whatever has left its owner's bag is no longer offered, and stacks must not change unseen.
func _check_items() -> void:
	for side: int in 2:
		_check_side(side)


func _check_side(side: int) -> void:
	for item: ItemInstance in offers[side].items():
		if sides[side].inventory.bag.find(item.uid) != item:
			offers[side].remove(item)
			_note_change()
		elif _contents[item.uid] != _contents_of(item):
			_contents[item.uid] = _contents_of(item)
			_note_change()


func _finish() -> void:
	if Inventory.swap(sides[0].inventory, offers[0].items(), sides[1].inventory, offers[1].items()):
		end(true)
		return
	accepted = [false, false]
	for player: Player in sides:
		player.inventory.message.emit("No room for this trade")
	changed.emit()


func _note_change() -> void:
	accepted = [false, false]
	lock_left = LOCK_TIME
	revision += 1
	changed.emit()

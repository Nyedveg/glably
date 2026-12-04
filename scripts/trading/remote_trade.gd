class_name RemoteTrade
extends TradeSession
## A trade with a friend on another machine. Each of the two machines has its own: side 0 is the own player, side 1
## the friend as shown here. Both tell each other their offers and whether they accept ([method Talk.tell_trade]), and an
## acceptance counts only if it was for the offers as both of them are now.
##
## The swap takes two steps, begun by the machine with the lower id: it takes its items out of the bag ([member held])
## and asks; the other one swaps its whole side, or refuses; the first then gets the new items, or its own back. So
## each bag is always as before or as after. If the connection breaks in between, the first gets its own items back:
## nobody loses anything, though the other one may have swapped already.

## Own items out of the bag while the friend's machine is asked, with the cells they came from.
var held: Dictionary[ItemInstance, Vector2i] = {}
var is_waiting: bool = false

var _talk: Talk
var _begins_swap: bool = false
## How often each offer has changed, as both sides count it.
var _own_count: int = 0
var _their_count: int = 0
## The own offer as it was told last.
var _told: Array = []


func _init(own: Player, friend: Player, talk: Talk) -> void:
	super(own, friend)
	_talk = talk
	_begins_swap = talk.session.id_of(own) < talk.session.id_of(friend)


func apply(player: Player, command: TradeCommand) -> void:
	if is_waiting or player != sides[0]:
		return
	var had_accepted: bool = accepted[0]
	super(player, command)
	if not is_over and accepted[0] != had_accepted:
		_tell(&"accept" if accepted[0] else &"reconsider", [_own_count, _their_count])


func step(delta: float) -> void:
	if not is_waiting:
		super(delta)


## Ends it for both. Not while the friend's machine is asked: then it ends with the answer.
func end(is_done: bool) -> void:
	if is_over or is_waiting:
		return
	if not is_done:
		_tell(&"end", [])
	super(is_done)


## Something the friend's machine said about this trade. Nonsense does nothing, or ends it.
func take(kind: StringName, args: Array) -> void:
	match kind:
		&"offer" when NetCheck.fits(args, [TYPE_INT, TYPE_ARRAY]):
			# Read also while waiting: that machine will refuse the swap, since the offers have changed.
			_take_offer(args[0], args[1])
		&"accept" when args == [_their_count, _own_count] and not is_waiting:
			accepted[1] = true
			changed.emit()
		&"reconsider" when not is_waiting:
			accepted[1] = false
			changed.emit()
		&"swap" when not is_waiting and not _begins_swap:
			_answer(args)
		&"done" when is_waiting:
			_receive()
		&"no" when NetCheck.fits(args, [TYPE_BOOL]) and (is_waiting or not _begins_swap):
			_take_back()
			_fail(args[0])
		&"end":
			_take_back()
			super.end(false)


## The friend is gone, from the map or from the game.
func break_off() -> void:
	_take_back()
	super.end(false)


func _tell(kind: StringName, args: Array) -> void:
	if is_instance_valid(_talk) and _talk.is_inside_tree():
		_talk.tell_trade(sides[1], kind, args)


## Only the own bag is here.
func _check_items() -> void:
	_check_side(0)


func _note_change() -> void:
	super()
	var offer: Array = CharacterSave.grid_list(offers[0])
	if offer != _told:
		_told = offer
		_own_count += 1
		_tell(&"offer", [_own_count, offer])


func _take_offer(count: int, offer: Array) -> void:
	offers[1] = InventoryGrid.new(OFFER_SIZE)
	var items: Dictionary[ItemInstance, Vector2i] = CharacterSave.bag_from(offer.slice(0, OFFER_SIZE.x * OFFER_SIZE.y))
	for item: ItemInstance in items:
		if not offers[1].place(item, items[item]):
			end(false)
			return
	_their_count = count
	_note_change()


## Both have accepted. One machine begins, the other waits to be asked.
func _finish() -> void:
	if not _begins_swap:
		return
	if not sides[0].inventory.can_trade(offers[0].items(), offers[1].items()):
		_tell(&"no", [true])
		_fail(true)
		return
	for item: ItemInstance in offers[0].items():
		held[item] = sides[0].inventory.bag.cell_of(item)
	sides[0].inventory.trade(offers[0].items(), [])
	is_waiting = true
	_tell(&"swap", [_own_count, _their_count])


## The friend's items are out of their bag. Swaps the whole own side, or says why not.
func _answer(args: Array) -> void:
	_check_items()
	var is_agreed: bool = accepted[0] and args == [_their_count, _own_count]
	if is_agreed and sides[0].inventory.trade(offers[0].items(), offers[1].items()):
		_tell(&"done", [])
		end(true)
		return
	_tell(&"no", [is_agreed])
	_fail(is_agreed)


func _receive() -> void:
	is_waiting = false
	held.clear()
	if not sides[0].inventory.trade([], offers[1].items()):
		# Something else came into the bag meanwhile.
		var loose: Dictionary[ItemInstance, Vector2i] = {}
		for item: ItemInstance in offers[1].items():
			loose[item] = InventoryGrid.NO_CELL
		sides[0].inventory.restore({}, loose)
	end(true)


func _take_back() -> void:
	is_waiting = false
	if not held.is_empty():
		sides[0].inventory.restore({}, held)
		held.clear()


func _fail(for_room: bool) -> void:
	accepted = [false, false]
	if for_room:
		sides[0].inventory.message.emit("No room for this trade")
	changed.emit()

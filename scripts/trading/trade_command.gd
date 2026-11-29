class_name TradeCommand
extends RefCounted
## A request during a trade. Queued on the player and applied inside the tick, so a server can receive
## and check it like any other input.

enum Type { OFFER, TAKE_BACK, ACCEPT, RECONSIDER, CANCEL }

var type: Type = Type.CANCEL
## The item, for offering and taking back.
var uid: int = 0
## Only for accepting: the state of the trade it was decided on. See [member TradeSession.revision].
var revision: int = 0


static func offer(item: ItemInstance) -> TradeCommand:
	return _make(Type.OFFER, item.uid)


static func take_back(item: ItemInstance) -> TradeCommand:
	return _make(Type.TAKE_BACK, item.uid)


static func accept(seen_revision: int) -> TradeCommand:
	var command: TradeCommand = _make(Type.ACCEPT, 0)
	command.revision = seen_revision
	return command


static func reconsider() -> TradeCommand:
	return _make(Type.RECONSIDER, 0)


static func cancel() -> TradeCommand:
	return _make(Type.CANCEL, 0)


## Returns a plain dictionary, suitable for sending over the network.
func to_dict() -> Dictionary:
	return {"type": type, "uid": uid, "revision": revision}


## Builds a command from untrusted data. Returns null if it makes no sense.
static func from_dict(data: Dictionary) -> TradeCommand:
	var raw_type: Variant = data.get("type")
	var raw_uid: Variant = data.get("uid", 0)
	var raw_revision: Variant = data.get("revision", 0)
	if not (raw_type is int and raw_uid is int and raw_revision is int):
		return null
	var type_value: int = raw_type
	if type_value not in Type.values():
		return null
	var command: TradeCommand = _make(type_value as Type, raw_uid)
	command.revision = raw_revision
	return command


static func _make(new_type: Type, new_uid: int) -> TradeCommand:
	var command: TradeCommand = TradeCommand.new()
	command.type = new_type
	command.uid = new_uid
	return command

class_name MerchantCommand
extends RefCounted
## A request to a merchant: take one of its offers, combine six pieces of gear, or melt or raise one item
## at the Blacksmith. Queued on the player and carried out inside the tick, so a server can check it like
## any other input.

## Appended only: the order is part of what is sent.
enum Type { OFFER, TRADE_UP, MELT, TEMPER }

## Items combined at once: six, so there is always room for what comes back, or nearly.
const TRADE_UP_COUNT: int = 6

## Whom it is for. Not sent; a server finds the merchant itself.
var merchant: Merchant
var type: Type = Type.OFFER
## Which offer, for [constant Type.OFFER].
var offer: int = 0
## The items to combine, for [constant Type.TRADE_UP]; the one item to melt or raise, for
## [constant Type.MELT] and [constant Type.TEMPER].
var uids: Array[int] = []


static func take_offer(to: Merchant, index: int) -> MerchantCommand:
	var command: MerchantCommand = MerchantCommand.new()
	command.merchant = to
	command.type = Type.OFFER
	command.offer = index
	return command


static func trade_up(to: Merchant, items: Array[ItemInstance]) -> MerchantCommand:
	var command: MerchantCommand = MerchantCommand.new()
	command.merchant = to
	command.type = Type.TRADE_UP
	for item: ItemInstance in items:
		command.uids.append(item.uid)
	return command


## Melts one item of the bag into letters.
static func melt(to: Merchant, item: ItemInstance) -> MerchantCommand:
	return _for_one(to, Type.MELT, item)


## Raises one item of the bag by a tier, for letters.
static func temper(to: Merchant, item: ItemInstance) -> MerchantCommand:
	return _for_one(to, Type.TEMPER, item)


static func _for_one(to: Merchant, kind: Type, item: ItemInstance) -> MerchantCommand:
	var command: MerchantCommand = MerchantCommand.new()
	command.merchant = to
	command.type = kind
	command.uids.append(item.uid)
	return command


## Returns a plain dictionary, suitable for sending over the network.
func to_dict() -> Dictionary:
	return {"type": type, "offer": offer, "uids": uids.duplicate()}


## Builds a command from untrusted data. Returns null if it makes no sense.
static func from_dict(data: Dictionary) -> MerchantCommand:
	var raw_type: Variant = data.get("type")
	var raw_offer: Variant = data.get("offer", 0)
	var raw_uids: Variant = data.get("uids", [])
	if not (raw_type is int and raw_offer is int and raw_uids is Array):
		return null
	var type_value: int = raw_type
	var offer_value: int = raw_offer
	if type_value not in Type.values() or offer_value < 0:
		return null
	var command: MerchantCommand = MerchantCommand.new()
	command.type = type_value as Type
	command.offer = offer_value
	for uid: Variant in raw_uids as Array:
		if not uid is int or (uid as int) in command.uids:
			return null
		command.uids.append(uid as int)
	if command.type == Type.TRADE_UP and command.uids.size() != TRADE_UP_COUNT:
		return null
	if (command.type == Type.MELT or command.type == Type.TEMPER) and command.uids.size() != 1:
		return null
	return command

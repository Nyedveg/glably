class_name Merchant
extends Interactable
## Someone who swaps items and takes no coins, like Gobšas: fixed offers (all of these for that one),
## and three items of one tier for a random one of the next. Carries out the [MerchantCommand]s of
## players nearby inside their tick; only [method Inventory.exchange] moves the items.

@export var display_name: String = ""
## What it says on its panel.
@export_multiline var greeting: String = ""
@export var offers: Array[MerchantOffer] = []
## What trading up can give, by weight.
@export var trade_up_pool: LootTable
## Its trades up roll the same way on every machine.
@export var random_seed: int = 7

var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	super()
	_random.seed = random_seed


## Carries out a request of a player. Returns true if items changed hands.
func handle(player: Player, command: MerchantCommand) -> bool:
	if not is_near(player) or player.stats.is_dead():
		return false
	match command.type:
		MerchantCommand.Type.OFFER:
			return _take_offer(player, command.offer)
		MerchantCommand.Type.TRADE_UP:
			return _trade_up(player, command.uids)
	return false


## Returns true if a player stands close enough to trade.
func is_near(player: Player) -> bool:
	return player.global_position.distance_to(global_position) <= reach + 1.0


## Returns how many of which items an offer would take from a player, the smallest first, or nothing if
## something is missing. Only the bag and the hotbar count, never what is worn.
func payment_for(player: Player, index: int) -> Dictionary[ItemInstance, int]:
	var taken: Dictionary[ItemInstance, int] = {}
	if index < 0 or index >= offers.size():
		return taken
	for part: OfferPart in offers[index].wants:
		var left: int = part.count
		for item: ItemInstance in _matching(player, part):
			var take: int = mini(left, item.count - taken.get(item, 0))
			if take > 0:
				taken[item] = taken.get(item, 0) + take
				left -= take
		if left > 0:
			return {} as Dictionary[ItemInstance, int]
	return taken


## Returns true if a player has everything an offer wants.
func can_offer(player: Player, index: int) -> bool:
	return not payment_for(player, index).is_empty()


## Returns why these items cannot be traded up, or nothing if they can.
static func trade_up_problem(items: Array[ItemInstance]) -> String:
	if items.size() != MerchantCommand.TRADE_UP_COUNT:
		return "Three items are needed"
	for item: ItemInstance in items:
		if item.data is ConsumableData:
			return "Not consumables"
		if item.quality.rank != items[0].quality.rank:
			return "All of one tier"
	if items[0].quality.rank >= ItemQuality.all().size() - 1:
		return "Nothing is better"
	return ""


func _take_offer(player: Player, index: int) -> bool:
	var taken: Dictionary[ItemInstance, int] = payment_for(player, index)
	if taken.is_empty():
		player.inventory.message.emit("%s wants more" % display_name)
		return false
	var offer: MerchantOffer = offers[index]
	return player.inventory.exchange(taken, ItemInstance.create(offer.gives, offer.gives_quality))


func _trade_up(player: Player, uids: Array[int]) -> bool:
	var items: Array[ItemInstance] = []
	for uid: int in uids:
		var item: ItemInstance = player.inventory.bag.find(uid)
		if item == null or item in items:
			player.inventory.message.emit("Only from the bag")
			return false
		items.append(item)
	var problem: String = trade_up_problem(items)
	if not problem.is_empty():
		player.inventory.message.emit(problem)
		return false
	var data: ItemData = trade_up_pool.pick_item(_random) if trade_up_pool != null else null
	if data == null:
		return false
	var reward: ItemInstance = ItemInstance.create(data, ItemQuality.all()[items[0].quality.rank + 1])
	reward.roll_skin(_random)
	var taken: Dictionary[ItemInstance, int] = {}
	for item: ItemInstance in items:
		taken[item] = item.count
	return player.inventory.exchange(taken, reward)


## Owned items that count for a part, in the bag and the hotbar, the smallest first.
func _matching(player: Player, part: OfferPart) -> Array[ItemInstance]:
	var found: Array[ItemInstance] = []
	var owned: Array[ItemInstance] = player.inventory.bag.items()
	for slot: Equipment.Slot in Hotbar.SLOTS:
		var item: ItemInstance = player.inventory.equipment.get_item(slot)
		if item != null:
			owned.append(item)
	for item: ItemInstance in owned:
		if item.data == part.item and (part.lowest == null or item.quality.rank >= part.lowest.rank):
			found.append(item)
	found.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.quality.rank < b.quality.rank)
	return found

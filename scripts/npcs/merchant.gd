class_name Merchant
extends Interactable
## Someone who swaps items and takes no coins: fixed [member offers] to barter for (all of these for that one),
## six pieces of gear to combine into one of a better tier (Gobshas only does that), or, if it [member smiths]
## (the Blacksmith), an item melted into letters and an item raised by a tier for letters. Carries out the
## [MerchantCommand]s of players nearby inside their tick; only [method Inventory.exchange] moves the items.

## Six pieces of gear became [param item] for [param player]: the wheel in [MerchantPanel] shows how.
signal combined(player: Player, item: ItemInstance)

## How many tiers above the average of what is given a combined item lies: the rest of a tier is the chance
## of one more. So six of F give E, and one time in four D.
const COMBINE_STEP: float = 1.25

@export var display_name: String = ""
## What it says when talked to, see [MerchantDialogue].
@export_multiline var greeting: String = ""
## What a portrait of it looks at, like its head. Only looks; null for itself.
@export var face: Node3D
@export var offers: Array[MerchantOffer] = []
## What combining can give, by weight. Empty for a merchant who does not.
@export var trade_up_pool: LootTable
## Its trades up roll the same way on every machine.
@export var random_seed: int = 7

@export_group("Smithing")
## Melts items with a tier into letters, and raises items by a tier for letters (the Blacksmith).
@export var smiths: bool = false
## Letters of the new tier that raising an item by one costs.
@export var temper_cost: int = 4
## A legendary item costs this many times as many letters.
@export var legendary_factor: int = 2
## What items melt into: a letter of their tier; relics and a boss's items Ω letters, legendary items Ψ
## letters, one for every tier from F.
@export var letter: ConsumableData
@export var omega_letter: ConsumableData
@export var psi_letter: ConsumableData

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
		MerchantCommand.Type.MELT:
			return smiths and _melt(player, command.uids)
		MerchantCommand.Type.TEMPER:
			return smiths and _temper(player, command.uids)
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


## Returns why these items cannot be combined, or nothing if they can.
static func trade_up_problem(items: Array[ItemInstance]) -> String:
	if items.any(func(item: ItemInstance) -> bool: return item.data is ConsumableData):
		return "Not consumables"
	if items.size() != MerchantCommand.TRADE_UP_COUNT:
		return "Six items are needed"
	if tier_place(average_score(items)) >= ItemQuality.all().size() - 1:
		return "Nothing is better"
	return ""


## Returns the mean [GearScore] of some items.
static func average_score(items: Array[ItemInstance]) -> float:
	var total: float = 0.0
	for item: ItemInstance in items:
		total += GearScore.of_item(item)
	return total / maxf(items.size(), 1.0)


## Returns where a gear score lies among the tiers: 0 for F's 100, 1 for E's 117, 0.5 halfway between.
static func tier_place(score: float) -> float:
	var tiers: Array[ItemQuality] = ItemQuality.all()
	for i: int in tiers.size() - 1:
		if score < tiers[i + 1].value * 100.0:
			return i + clampf(inverse_lerp(tiers[i].value, tiers[i + 1].value, score / 100.0), 0.0, 1.0)
	return tiers.size() - 1.0


## Returns the tiers these items may be combined into and how likely each is, the lower first.
static func combine_odds(items: Array[ItemInstance]) -> Dictionary[ItemQuality, float]:
	var tiers: Array[ItemQuality] = ItemQuality.all()
	var place: float = minf(tier_place(average_score(items)) + COMBINE_STEP, tiers.size() - 1.0)
	var odds: Dictionary[ItemQuality, float] = {}
	var more: float = snappedf(place - floorf(place), 0.01)
	if more < 1.0:
		odds[tiers[floori(place)]] = 1.0 - more
	if more > 0.0:
		odds[tiers[ceili(place)]] = more
	return odds


## Returns why an item cannot be melted or raised at all, or nothing if it can.
static func smith_problem(item: ItemInstance) -> String:
	if not item.has_tier() or (item.data is ConsumableData and (item.data as ConsumableData).is_scrap):
		return "Only items with a tier"
	return ""


## Returns why an item cannot be raised, letters aside, or nothing if it can.
static func temper_problem(item: ItemInstance) -> String:
	var problem: String = smith_problem(item)
	if problem.is_empty() and item.quality.rank >= item.data.top_rank():
		return "Nothing is better"
	return problem


## What melting an item gives, as a new stack: one letter of its tier, or its special letters, one for every
## tier from F (a C relic gives four Ω letters).
func melted(item: ItemInstance) -> ItemInstance:
	var special: ConsumableData = special_letter(item.data)
	if special == null:
		return ItemInstance.create(letter, item.quality)
	var letters: ItemInstance = ItemInstance.create(special)
	letters.count = item.quality.rank + 1
	return letters


## The letters raising an item by one tier costs, as stacks: [member temper_cost] letters of the new tier
## (twice as many for a legendary item), and for relics, a boss's items and legendary items their special
## letters, as many as the new tier would melt into.
func temper_price(item: ItemInstance) -> Array[ItemInstance]:
	var next: ItemQuality = ItemQuality.all()[mini(item.quality.rank + 1, ItemQuality.all().size() - 1)]
	var plain: ItemInstance = ItemInstance.create(letter, next)
	plain.count = temper_cost * (legendary_factor if item.data.category == ItemData.Category.LEGENDARY else 1)
	var price: Array[ItemInstance] = [plain]
	var special: ConsumableData = special_letter(item.data)
	if special != null:
		var extra: ItemInstance = ItemInstance.create(special)
		extra.count = next.rank + 1
		price.append(extra)
	return price


## The owned letters a price takes, or nothing if some are missing. Only the bag and the hotbar count.
func letters_for(player: Player, price: Array[ItemInstance]) -> Dictionary[ItemInstance, int]:
	var taken: Dictionary[ItemInstance, int] = {}
	for part: ItemInstance in price:
		var left: int = part.count
		for item: ItemInstance in _owned(player):
			if left > 0 and item.data == part.data and item.quality == part.quality:
				taken[item] = mini(left, item.count)
				left -= taken[item]
		if left > 0:
			return {} as Dictionary[ItemInstance, int]
	return taken


## Returns how many of a price's letters a player owns, in its order.
func letters_owned(player: Player, price: Array[ItemInstance]) -> Array[int]:
	var owned: Array[int] = []
	for part: ItemInstance in price:
		var count: int = 0
		for item: ItemInstance in _owned(player):
			if item.data == part.data and item.quality == part.quality:
				count += item.count
		owned.append(count)
	return owned


## The special letter an item melts into and needs to be raised: Ψ for legendary items, Ω for relics and a
## boss's items, null for the rest.
func special_letter(data: ItemData) -> ConsumableData:
	if data.category == ItemData.Category.LEGENDARY:
		return psi_letter
	if data.category == ItemData.Category.RELIC or data.boss_tier != null:
		return omega_letter
	return null


func _melt(player: Player, uids: Array[int]) -> bool:
	var item: ItemInstance = _one_from_bag(player, uids)
	if item == null:
		return false
	var problem: String = smith_problem(item)
	if not problem.is_empty():
		player.inventory.message.emit(problem)
		return false
	return player.inventory.exchange({item: item.count} as Dictionary[ItemInstance, int], melted(item))


func _temper(player: Player, uids: Array[int]) -> bool:
	var item: ItemInstance = _one_from_bag(player, uids)
	if item == null:
		return false
	var problem: String = temper_problem(item)
	if not problem.is_empty():
		player.inventory.message.emit(problem)
		return false
	var taken: Dictionary[ItemInstance, int] = letters_for(player, temper_price(item))
	if taken.is_empty():
		player.inventory.message.emit("Not enough letters")
		return false
	taken[item] = 1
	var raised: ItemInstance = ItemInstance.create(item.data, ItemQuality.all()[item.quality.rank + 1])
	raised.pattern = item.pattern
	raised.version = item.version
	return player.inventory.exchange(taken, raised)


func _one_from_bag(player: Player, uids: Array[int]) -> ItemInstance:
	var item: ItemInstance = player.inventory.bag.find(uids[0]) if uids.size() == 1 else null
	if item == null:
		player.inventory.message.emit("Only from the bag")
	return item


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
	var odds: Dictionary[ItemQuality, float] = combine_odds(items)
	var tier: ItemQuality = odds.keys()[_random.rand_weighted(PackedFloat32Array(odds.values()))]
	var data: ItemData = _pick_gear(tier)
	if data == null:
		return false
	var reward: ItemInstance = ItemInstance.create(data, tier)
	reward.roll_skin(_random)
	var taken: Dictionary[ItemInstance, int] = {}
	for item: ItemInstance in items:
		taken[item] = item.count
	# Six go and one comes, but a large one may still not fit between the others: then it lies at the feet.
	if not player.inventory.exchange(taken, reward, true):
		return false
	combined.emit(player, reward)
	return true


## A piece of gear from [member trade_up_pool] by weight that exists at [param tier]: gear is combined into
## gear, never into a consumable or a pet.
func _pick_gear(tier: ItemQuality) -> ItemData:
	if trade_up_pool == null:
		return null
	var gear: Array[LootEntry] = trade_up_pool.entries.filter(func(entry: LootEntry) -> bool:
		return not entry.item is ConsumableData and entry.item.kind != ItemData.Kind.PET and entry.item.exists_at(tier) and tier.rank <= entry.item.top_rank())
	var weights: PackedFloat32Array = []
	for entry: LootEntry in gear:
		weights.append(entry.weight)
	return gear[_random.rand_weighted(weights)].item if not gear.is_empty() else null


## Owned items that count for a part, in the bag and the hotbar, the smallest first, and of equal
## tiers those in the bag first, so that their room is free for what is given.
func _matching(player: Player, part: OfferPart) -> Array[ItemInstance]:
	var found: Array[ItemInstance] = []
	for item: ItemInstance in _owned(player):
		if item.data == part.item and (part.lowest == null or item.quality.rank >= part.lowest.rank):
			found.append(item)
	var in_bag: Callable = func(item: ItemInstance) -> int: return 0 if player.inventory.bag.find(item.uid) != null else 1
	found.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.quality.rank < b.quality.rank or (a.quality.rank == b.quality.rank and in_bag.call(a) < in_bag.call(b)))
	return found


## What a player owns in the bag and the hotbar, never what is worn.
func _owned(player: Player) -> Array[ItemInstance]:
	var owned: Array[ItemInstance] = player.inventory.bag.items()
	for slot: Equipment.Slot in Hotbar.SLOTS:
		var item: ItemInstance = player.inventory.equipment.get_item(slot)
		if item != null:
			owned.append(item)
	return owned

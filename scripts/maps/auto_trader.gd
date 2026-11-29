class_name AutoTrader
extends Node
## Makes a player that nobody controls something to trade with: gives it a class, a level and items,
## agrees to every trade, offers one item and accepts shortly after the other side. For testing.

@export var player: Player
@export var class_id: StringName = &"knight"
@export var level: int = 7
## Worn from the start.
@export var worn: Array[ItemData] = []
## Offered one after the other.
@export var goods: Array[ItemData] = []
@export var quality: ItemQuality
## Seconds it takes to think.
@export var pause: float = 0.6

var _wait: float = 0.0
var _has_started: bool = false


func _ready() -> void:
	await player.ready
	player.queue_class(class_id)
	player.trading.session_changed.connect(_on_session_changed)
	player.trading.asked.connect(_on_asked)


func _physics_process(delta: float) -> void:
	# The class has to be there first; it empties the bag.
	if not _has_started and player.tick > 1:
		_has_started = true
		_fill()
	_wait = maxf(_wait - delta, 0.0)
	if _wait > 0.0:
		return
	if player.trading.session != null:
		_trade(player.trading.session)
	elif player.trading.asked_by != null:
		player.trading.ask(player.trading.asked_by)


func _fill() -> void:
	player.progression.queue_level(level)
	for data: ItemData in worn:
		var item: ItemInstance = ItemInstance.create(data, quality)
		if player.inventory.pick_up(item):
			player.inventory.apply(InventoryCommand.to_slot(item))
	for data: ItemData in goods:
		player.inventory.pick_up(ItemInstance.create(data, quality))
	player.stats.reset()


func _trade(session: TradeSession) -> void:
	var side: int = session.side_of(player)
	var stock: Array[ItemInstance] = player.inventory.bag.items()
	if session.offers[side].items().is_empty() and not stock.is_empty():
		player.queue_trade(TradeCommand.offer(stock[0]))
		_wait = pause
	elif session.accepted[1 - side] and not session.accepted[side] and session.can_accept():
		player.queue_trade(TradeCommand.accept(session.revision))
		_wait = pause


func _on_session_changed(_session: TradeSession) -> void:
	_wait = pause


func _on_asked(_by: Player) -> void:
	_wait = pause

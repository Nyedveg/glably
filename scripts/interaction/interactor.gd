class_name Interactor
extends Node
## Finds the nearest item, other player or [Interactable] in reach. Picks items up or puts them on,
## pokes players, uses doors and merchants (by telling, see [signal interacted]), and puts dropped
## items on the ground.

## A [WorldItem], another [Player], an [Interactable], or null.
signal candidate_changed(candidate: Node3D)
## Used an [Interactable], like a door or a merchant. What it does is up to whoever listens.
signal interacted(target: Interactable)
## Poked someone.
signal poked(other: Player)
## Was poked by someone.
signal got_poked(by: Player)
## Picked up an item or put it on from the ground.
signal took(item: ItemInstance)

@export var inventory: Inventory
@export var body: CharacterBody3D
@export var reach: float = 1.8
## Reach for other players.
@export var player_reach: float = 2.2
## Seconds between two pokes.
@export var poke_interval: float = 0.4
## Where dropped items land, in front of the body.
@export var drop_distance: float = 0.9
## Seconds until a dropped item vanishes.
@export var drop_lifetime: float = 300.0
## Seconds between two draws of the enemies near while helping someone up.
@export var draw_interval: float = 0.5

var candidate: Node3D

var _aim: Vector2 = InputFrame.DEFAULT_AIM
var _poke_wait: float = 0.0
## Until helping someone up draws the enemies near again.
var _draw_wait: float = 0.0
## The candidate may vanish on its own, so it cannot be compared itself.
var _candidate_id: int = 0


func _ready() -> void:
	inventory.dropped.connect(_on_dropped)


## Processes one tick.
func step(frame: InputFrame, delta: float) -> void:
	_aim = frame.aim
	_poke_wait = maxf(_poke_wait - delta, 0.0)
	_draw_wait = maxf(_draw_wait - delta, 0.0)
	var nearest: Node3D = _find_nearest()
	var downed: Player = nearest as Player
	if downed != null and downed.is_downed() and not downed.is_gone:
		# Holding interact on a downed ally gets them up; a single press does not poke them.
		if frame.is_held(InputActions.INTERACT) and downed.stats.is_ally((body as Player).stats.team):
			downed.help_up()
			_draw_enemies()
	elif nearest != null and frame.is_pressed(InputActions.INTERACT):
		if nearest is Player:
			_poke(nearest as Player)
		elif nearest is Interactable:
			interacted.emit(nearest as Interactable)
		elif _pick(nearest as WorldItem, false):
			nearest = _find_nearest()
	elif nearest is WorldItem and frame.is_pressed(InputActions.EQUIP):
		if _pick(nearest as WorldItem, true):
			nearest = _find_nearest()
	var nearest_id: int = nearest.get_instance_id() if nearest != null else 0
	if nearest_id != _candidate_id:
		_candidate_id = nearest_id
		candidate = nearest
		candidate_changed.emit(candidate)


## Returns the player in reach if it is nearer than any item, or null.
func partner() -> Player:
	return candidate as Player if is_instance_valid(candidate) else null


## Puts an item from the ground into the bag, or on with [param wears]. Returns true if it is gone from there now. In a
## friend's game the host is asked, who gives it to whoever comes first, see [method receive].
func _pick(world_item: WorldItem, wears: bool) -> bool:
	if not NetSession.decides(world_item):
		if inventory.can_take(world_item.item, wears):
			WorldLink.ask(world_item, &"take", [wears])
		return false
	if not _gain(world_item.item, wears):
		return false
	world_item.take()
	return true


## The host gave what was asked for. What does not fit any more goes back to the ground.
func receive(item: ItemInstance, wears: bool) -> void:
	if (body as Player).is_gone or not _gain(item, wears):
		_on_dropped(item)


func _gain(item: ItemInstance, wears: bool) -> bool:
	if not (inventory.wear_from_ground(item) if wears else inventory.pick_up(item)):
		return false
	took.emit(item)
	if not wears:
		_to_hotbar(item)
	return true


## A consumable that went into the bag moves on into a free slot of the hotbar, if there is one. Letters stay.
func _to_hotbar(item: ItemInstance) -> void:
	if not item.data is ConsumableData or (item.data as ConsumableData).is_scrap or inventory.bag.find(item.uid) == null:
		return
	for slot: Equipment.Slot in Hotbar.SLOTS:
		if inventory.equipment.get_item(slot) == null:
			inventory.apply(InventoryCommand.to_slot(item, slot))
			return


## Helping someone up is loud: every [member draw_interval] seconds the enemies near the helper turn on
## them (see [member Player.revive_draw]), so nobody keeps them all away while another revives in peace.
func _draw_enemies() -> void:
	var helper: Player = body as Player
	if _draw_wait > 0.0 or helper.revive_draw == null:
		return
	_draw_wait = draw_interval
	var from: Vector3 = HitQuery.center_of(helper)
	for near: Node3D in HitQuery.find(helper.get_world_3d(), from, helper.revive_draw_reach, from, [helper.get_rid()]):
		var statuses: Statuses = Statuses.find_in(near)
		if statuses != null and not statuses.stats.is_ally(helper.stats.team):
			statuses.apply(helper.revive_draw, helper, 1.0, null, helper.revive_draw_time / helper.revive_draw.duration)


## Only seen and felt; nothing else happens.
func _poke(other: Player) -> void:
	if _poke_wait > 0.0:
		return
	_poke_wait = poke_interval
	poked.emit(other)
	other.interactor.got_poked.emit(body as Player)


## Of an item and a player at the same distance, the item. Doors and merchants only if neither is near.
func _find_nearest() -> Node3D:
	var best: Node3D = null
	var best_distance: float = reach
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		var world_item: WorldItem = node as WorldItem
		var distance: float = world_item.global_position.distance_to(body.global_position)
		if distance <= best_distance:
			best = world_item
			best_distance = distance
	if best == null:
		best_distance = player_reach
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var other: Player = node as Player
		var distance: float = other.global_position.distance_to(body.global_position)
		if other != body and (distance < best_distance or (best == null and distance <= best_distance)):
			best = other
			best_distance = distance
	if best != null:
		return best
	var nearest: float = INF
	for node: Node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var thing: Interactable = node as Interactable
		var distance: float = thing.global_position.distance_to(body.global_position)
		if distance <= thing.reach and distance < nearest:
			best = thing
			nearest = distance
	return best


func _on_dropped(item: ItemInstance) -> void:
	WorldItem.spawn(body.get_parent(), item, DropPoint.find(body, _aim, drop_distance), drop_lifetime, body.global_position + Vector3.UP * DropPoint.HEIGHT)

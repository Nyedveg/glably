class_name DugGrave
extends Interactable
## An open grave that a player searches once with the interact key: an item arcs out of it (at most of
## the dungeon's rank), or something climbs out. The [DungeonLayout] seeds its generator and grows what
## climbs out for the party; without a layout it only gives items. With friends the host opens it.

## Chance of an item; otherwise an enemy climbs out.
@export_range(0.0, 1.0, 0.05) var item_chance: float = 0.55
@export var loot: LootTable
## Optional, rolled first (its [member LootTable.amount] is the chance): what it gives is found
## instead, like a boss's item now and then.
@export var rares: LootTable
## What may climb out; empty for the dungeon's pool.
@export var pool: Array[PackedScene] = []
## How far in front of it (+Z) things come out.
@export var out_distance: float = 1.3
## Seconds an item lies once out.
@export var item_lifetime: float = 300.0
## Optional: a lid that is moved by [member lid_moved] (in its parent's space) once searched, like a
## sealed coffin's sliding aside. One pose, no animation.
@export var lid: Node3D
@export var lid_moved: Vector3 = Vector3(0.0, 0.0, 0.0)

var layout: DungeonLayout
var random: RandomNumberGenerator = RandomNumberGenerator.new()
var is_searched: bool = false


func _ready() -> void:
	super()
	add_to_group(WorldLink.STATE_GROUP)
	prompt = "Search"
	# Seeded by where it lies until a layout seeds it.
	random.seed = hash(Vector3i(global_position * 10.0))


## Searches it, once: an item for [param player], or an enemy that climbs out at once.
func search(player: Player) -> void:
	if is_searched:
		return
	if not NetSession.decides(self):
		WorldLink.ask(self, &"search")
		return
	_open_up()
	WorldLink.tell_state(self)
	if layout != null and random.randf() >= item_chance:
		layout.add_enemy(pool, position + transform.basis.z * out_distance, get_parent()).rise()
		return
	var highest: int = layout.rank if layout != null else -1
	var found: Array[ItemInstance] = []
	if rares != null:
		found = rares.roll(random, 0.0, player.stats.total_drop_quality(), highest)
	var item: ItemInstance = found[0] if not found.is_empty() else loot.roll_one(random, player.stats.total_drop_quality(), highest)
	if item == null:
		return
	WorldLink.found(player, item)
	var front: Vector3 = global_basis.z
	var where: Vector3 = DropPoint.find(self, Vector2(front.x, front.z).normalized(), out_distance)
	WorldItem.spawn(get_parent(), item, where, item_lifetime, global_position + Vector3.UP * 0.4)


func _open_up() -> void:
	is_searched = true
	remove_from_group(Interactable.GROUP)
	if lid != null:
		lid.position += lid_moved


func take_ask(by: Player, what: StringName, _args: Array) -> void:
	if what == &"search":
		search(by)


func net_state() -> Array:
	return [true] if is_searched else []


func take_net_state(state: Array) -> void:
	if not state.is_empty() and not is_searched:
		_open_up()

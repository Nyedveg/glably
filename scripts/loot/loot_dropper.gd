class_name LootDropper
extends Node
## Drops loot around its parent when the sibling [Stats] dies. The luck of the last attacker counts. With friends the
## host drops it, one pile for all and more in a dungeon (see [member party_bonus]). Without a sibling [Stats] it only
## rolls when asked, like the droppers of a dungeon's chest (see [method LootChest.fill]).

@export var table: LootTable
## How many times the table is rolled, like a tougher enemy that drops more.
@export_range(1, 5) var rolls: int = 1
## The best tier it drops, by rank (0 is F); what rolls higher drops at this tier. -1 for any.
@export var highest_tier: int = -1
## The worst tier it drops, by rank: a boss's gear is better. Tiers below it never roll.
@export var lowest_tier: int = 0
## Optional: a chest its loot goes into instead of the ground, like a boss's. The droppers of one body
## share one, see [method LootChest.for_body].
@export var chest: PackedScene
## Seed for what drops, together with the map's [member world_seed] and where it stands. The same
## seeds and the same kills drop the same on every machine.
@export var random_seed: int = 1
## How far from the parent items land.
@export var distance: float = 1.3
## Seconds until a drop vanishes.
@export var lifetime: float = 300.0
## Optional: where its items land around instead of around the parent, like loot falling from the belfry to the
## ground below. They still fly from the parent.
@export var spill: Node3D

## The map's seed for drops, drawn when it loads (see [GameShell]), so every visit drops differently.
## Tests fix it.
static var world_seed: int = 0
## How much more drops in this map for a party, as a share, see [member DungeonScaling.drops_per_player].
static var party_bonus: float = 0.0

var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _seeded: bool = false
var _post: Vector3 = Vector3.ZERO


func _ready() -> void:
	_post = (get_parent() as Node3D).position
	var stats: Stats = Stats.find_in(get_parent())
	if stats != null:
		stats.died.connect(_on_died.bind(stats))


## Rolls its table [member rolls] times within its tiers, for a killer's luck and the party.
func roll(random: RandomNumberGenerator, drop_amount: float = 0.0, drop_quality: float = 0.0) -> Array[ItemInstance]:
	var items: Array[ItemInstance] = []
	for i: int in rolls:
		items.append_array(table.roll(random, drop_amount + party_bonus, drop_quality, highest_tier, lowest_tier))
	return items


func _on_died(stats: Stats) -> void:
	var attacker: Node3D = stats.get_last_attacker()
	var killer: Stats = Stats.find_in(attacker) if attacker != null else null
	if killer == null or not NetSession.decides(get_parent()):
		return
	if not _seeded:
		# At the first death, when the map's seed is known.
		_random.seed = hash([world_seed, random_seed, Vector3i(_post * 10.0)])
		_seeded = true
	var actor: Node3D = get_parent() as Node3D
	var angle: float = _random.randf() * TAU
	var items: Array[ItemInstance] = roll(_random, killer.total_drop_amount(), killer.total_drop_quality())
	for item: ItemInstance in items:
		WorldLink.found(attacker, item)
	if chest != null:
		if not items.is_empty():
			LootChest.for_body(actor, chest).add(items)
		return
	for item: ItemInstance in items:
		var where: Vector3 = DropPoint.find(spill if spill != null else actor, Vector2.from_angle(angle), distance)
		WorldItem.spawn(actor.get_parent(), item, where, lifetime, actor.global_position + Vector3.UP * DropPoint.HEIGHT)
		angle += TAU * 0.28

class_name LootDropper
extends Node
## Drops loot around its parent when the sibling [Stats] dies. The luck of the last attacker
## counts.

@export var table: LootTable
## Seed for what drops, together with the position. Same seed and same kills drop the same on
## every machine.
@export var random_seed: int = 1
## How far from the parent items land.
@export var distance: float = 1.3
## Seconds until a drop vanishes.
@export var lifetime: float = 300.0

var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_random.seed = hash([random_seed, Vector3i((get_parent() as Node3D).position * 10.0)])
	var stats: Stats = Stats.find_in(get_parent())
	stats.died.connect(_on_died.bind(stats))


func _on_died(stats: Stats) -> void:
	var attacker: Node3D = stats.get_last_attacker()
	var killer: Stats = Stats.find_in(attacker) if attacker != null else null
	if killer == null:
		return
	var actor: Node3D = get_parent() as Node3D
	var angle: float = _random.randf() * TAU
	for item: ItemInstance in table.roll(_random, killer.total_drop_amount(), killer.total_drop_quality()):
		var where: Vector3 = DropPoint.find(actor, Vector2.from_angle(angle), distance)
		WorldItem.spawn(actor.get_parent(), item, where, lifetime)
		angle += TAU * 0.28

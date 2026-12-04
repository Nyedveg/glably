class_name Water
extends Node3D
## The sea round a dungeon's islands (the Undying Beach), its surface at this node's height. Whoever sinks
## deeper than [member depth] below it is taken out again: a player loses [member fall_share] of its whole
## health and is washed ashore where it last stood dry; an ordinary enemy drowns, a kill of whoever hurt it
## last; a heavy one ([member Enemy.weight] [member heavy_weight] and up) loses [member heavy_share] of its
## health and climbs out where it last stood; a familiar is gone. Items that would land in it come ashore
## ([method ashore]). Each machine sees to what it decides about. Nothing of it collides: its mesh is only
## looks, and enemies' ways end where the ground goes under ([RoomPaths]).

const GROUP: StringName = &"water"

## How far below the surface the feet may go: the shallows, where one only wades.
@export var depth: float = 0.9
@export_range(0.0, 1.0, 0.05) var fall_share: float = 0.2
@export var heavy_weight: int = 3
@export_range(0.0, 1.0, 0.05) var heavy_share: float = 0.5
## How far round a point it looks for dry ground.
@export var search_reach: float = 40.0
@export var splash_colors: PackedColorArray = PackedColorArray([Color(0.9, 1.0, 1.0), Color(0.4, 0.95, 0.9), Color(0.1, 0.45, 0.5)])

## Where each body last stood dry, by instance id.
var _dry: Dictionary[int, Vector3] = {}


func _ready() -> void:
	add_to_group(GROUP)


## The height of the surface.
func level() -> float:
	return global_position.y


## The water of the map [param node] is in, or null.
static func find(node: Node) -> Water:
	return node.get_tree().get_first_node_in_group(GROUP) as Water if node.is_inside_tree() else null


## Where something meant to lie at [param point] lies: there, or if that is under the water of the map
## [param node] is in, on the nearest dry ground.
static func ashore(node: Node, point: Vector3) -> Vector3:
	var water: Water = find(node)
	if water == null or point.y >= water.level():
		return point
	return water.nearest_dry(point)


## The dry ground nearest to [param point], looked for in rings round it; [param point] itself if there is none.
func nearest_dry(point: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var radius: float = 0.0
	while radius <= search_reach:
		var count: int = maxi(ceili(TAU * radius / 1.5), 1)
		for i: int in count:
			var angle: float = TAU * i / count
			var at: Vector3 = Vector3(point.x + cos(angle) * radius, 0.0, point.z + sin(angle) * radius)
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				Vector3(at.x, level() + 12.0, at.z), Vector3(at.x, level() + 0.05, at.z), HitQuery.WORLD_MASK)
			var hit: Dictionary = space.intersect_ray(ray)
			if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.7:
				return hit["position"]
		radius += 1.0
	return point


func _physics_process(_delta: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var player: Player = node as Player
		if player.mirror == null and not player.is_gone and _sank(player):
			_wash_ashore(player)
	for node: Node in get_tree().get_nodes_in_group(MapView.TARGET_GROUP):
		var enemy: Enemy = node as Enemy
		if enemy != null and _decides(enemy) and not enemy.is_down() and _sank(enemy):
			_drown(enemy)
	for node: Node in get_tree().get_nodes_in_group(Familiar.GROUP):
		var familiar: Familiar = node as Familiar
		if _decides(familiar) and _sank(familiar):
			_splash(familiar.global_position)
			familiar.leave()


## Remembers where [param body] stands dry; true once it has sunk too deep.
func _sank(body: CharacterBody3D) -> bool:
	var feet: float = body.global_position.y
	if feet < level() - depth:
		return true
	if feet >= level() and body.is_on_floor():
		_dry[body.get_instance_id()] = body.global_position
	return false


## Runs here, flies not, and is not asleep.
func _decides(enemy: Enemy) -> bool:
	var stats: Stats = Stats.find_in(enemy)
	return stats != null and not stats.mirrored and not enemy.flies and not enemy.dormant and enemy.can_process()


## Firm ground nearest to where [param body] last stood dry: that place may be an edge it was thrown from.
func _dry_spot(body: Node3D) -> Vector3:
	return nearest_dry(_dry.get(body.get_instance_id(), body.global_position))


func _wash_ashore(player: Player) -> void:
	_splash(player.global_position)
	player.stats.take_hit(Hit.make(player.stats.total_max_health() * fall_share, DamageType.Kind.ENVIRONMENT, Stats.NO_SOURCE))
	player.global_position = _dry_spot(player)
	player.movement.reset()
	player.reset_physics_interpolation()
	player.inventory.message.emit("Washed ashore")


## An ordinary enemy is gone, as a kill of whoever hurt it last; a heavy one climbs out hurt.
func _drown(enemy: Enemy) -> void:
	_splash(enemy.global_position)
	var stats: Stats = Stats.find_in(enemy)
	var heavy: bool = enemy.weight >= heavy_weight
	var amount: float = stats.total_max_health() * heavy_share if heavy else (stats.total_max_health() + stats.total_max_armor()) * 10.0
	var hit: Hit = Hit.make(amount, DamageType.Kind.ENVIRONMENT, Stats.NO_SOURCE, stats.get_last_attacker())
	hit.team = &""
	stats.take_hit(hit)
	if not enemy.is_down():
		enemy.global_position = _dry_spot(enemy)
		enemy.velocity = Vector3.ZERO
		enemy.reset_physics_interpolation()


func _splash(at: Vector3) -> void:
	WorldLink.explode(get_parent(), Vector3(at.x, level() + 0.2, at.z), 1.4, splash_colors)

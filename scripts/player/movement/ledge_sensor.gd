class_name LedgeSensor
extends RefCounted
## Looks for a ledge in arm's reach.

## Heights above the feet at which to feel for a wall, as shares of the highest reach.
const PROBE_SHARES: Array[float] = [0.17, 0.4, 0.63, 0.8, 0.96]
## How far behind the wall's face to look for its top.
const TOP_INSET: float = 0.15
## Room between the edge and the body after the vault.
const EDGE_MARGIN: float = 0.1
const SKIN: float = 0.04


## Returns the ledge in front of a body, or null. [param direction] is on the world XZ plane.
static func find(body: CharacterBody3D, config: MovementConfig, direction: Vector2) -> Ledge:
	if direction.is_zero_approx():
		return null
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var feet: Vector3 = body.global_position
	var forward: Vector3 = Vector3(direction.x, 0.0, direction.y).normalized()
	var wall: Dictionary = _find_wall(space, body, config, feet, forward)
	if wall.is_empty():
		return null
	var wall_point: Vector3 = wall["position"]
	var wall_normal: Vector3 = wall["normal"]
	var normal: Vector3 = Vector3(wall_normal.x, 0.0, wall_normal.z).normalized()

	var inside: Vector3 = wall_point - normal * TOP_INSET
	var top: Dictionary = _floor_below(space, body, config, Vector3(inside.x, feet.y + config.vault_max_height, inside.z), feet.y + config.vault_min_height)
	if top.is_empty():
		return null
	var top_y: float = (top["position"] as Vector3).y

	# There must be ground where the feet will be, about as high as the edge.
	var beyond: Vector3 = wall_point - normal * (config.collider_radius + EDGE_MARGIN)
	var ground: Dictionary = _floor_below(space, body, config, Vector3(beyond.x, top_y + 0.4, beyond.z), top_y - 0.4)
	if ground.is_empty():
		return null

	var ledge: Ledge = Ledge.new()
	ledge.edge = Vector3(wall_point.x, top_y, wall_point.z)
	ledge.normal = normal
	ledge.target = (ground["position"] as Vector3) + Vector3.UP * 0.02
	# The way up must be free, too.
	var above: Vector3 = Vector3(feet.x, maxf(ledge.target.y, top_y) + 0.02, feet.z)
	if not _is_free(space, body, config, above, config.crouch_height):
		return null
	if _is_free(space, body, config, ledge.target, config.stand_height):
		return ledge
	ledge.needs_crouch = true
	return ledge if _is_free(space, body, config, ledge.target, config.crouch_height) else null


## Closest near-vertical surface that faces the body.
static func _find_wall(space: PhysicsDirectSpaceState3D, body: CharacterBody3D, config: MovementConfig, feet: Vector3, forward: Vector3) -> Dictionary:
	var closest: Dictionary = {}
	var closest_distance: float = INF
	for share: float in PROBE_SHARES:
		var from: Vector3 = feet + Vector3.UP * config.vault_max_height * share
		var to: Vector3 = from + forward * (config.collider_radius + config.vault_reach)
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, HitQuery.WORLD_MASK, [body.get_rid()]))
		if hit.is_empty():
			continue
		var normal: Vector3 = hit["normal"]
		var is_wall: bool = absf(normal.y) <= sin(deg_to_rad(config.wall_max_tilt)) and normal.dot(forward) < -0.5
		var distance: float = from.distance_to(hit["position"])
		if is_wall and distance < closest_distance:
			closest = hit
			closest_distance = distance
	return closest


## Walkable surface below a point, not lower than [param lowest_y].
static func _floor_below(space: PhysicsDirectSpaceState3D, body: CharacterBody3D, config: MovementConfig, from: Vector3, lowest_y: float) -> Dictionary:
	var to: Vector3 = Vector3(from.x, lowest_y, from.z)
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, HitQuery.WORLD_MASK, [body.get_rid()]))
	if hit.is_empty() or (hit["normal"] as Vector3).angle_to(Vector3.UP) > deg_to_rad(config.floor_max_angle):
		return {}
	return hit


static func _is_free(space: PhysicsDirectSpaceState3D, body: CharacterBody3D, config: MovementConfig, feet: Vector3, height: float) -> bool:
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = config.collider_radius - SKIN
	shape.height = maxf(height - SKIN * 2.0, shape.radius * 2.0)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (height * 0.5 + SKIN * 0.5))
	query.collision_mask = body.collision_mask
	query.exclude = [body.get_rid()]
	return space.intersect_shape(query, 1).is_empty()

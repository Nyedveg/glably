class_name DropPoint
extends RefCounted
## Finds where something dropped beside a body lands: not through walls and not over a void.

## Height above a body's origin that things are dropped from.
const HEIGHT: float = 0.6


## [param direction] is on the world XZ plane, length 1.
static func find(body: Node3D, direction: Vector2, distance: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var exclude: Array[RID] = []
	if body is CollisionObject3D:
		exclude.append((body as CollisionObject3D).get_rid())
	var center: Vector3 = body.global_position + Vector3.UP * HEIGHT
	var target: Vector3 = center + Vector3(direction.x, 0.0, direction.y) * distance
	var wall: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(center, target, HitQuery.WORLD_MASK | HitQuery.BOUNDS_MASK, exclude))
	if not wall.is_empty():
		target = center
	for start: Vector3 in [target, center]:
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, start + Vector3.DOWN * 20.0, HitQuery.WORLD_MASK, exclude)
		var floor_hit: Dictionary = space.intersect_ray(ray)
		if not floor_hit.is_empty():
			return floor_hit["position"]
	return body.global_position

class_name HitQuery
extends RefCounted
## Finds bodies inside a sphere. Used by melee attacks and explosions.

## Physics layer 1.
const WORLD_MASK: int = 1
## Invisible walls only bodies meet (players and enemies): a map's edge. Shots, the camera and the
## movement sensors pass through.
const BOUNDS_MASK: int = 32
## Physics layers 2 (players) and 4 (hittable).
const DAMAGE_MASK: int = 2 | 8
## Physics layers 2 (players), 4 (hittable) and 5 (physics objects).
const PUSH_MASK: int = 2 | 8 | 16
const MAX_RESULTS: int = 32


## Returns everything with [Stats] in the sphere that [param from] has a clear line to. With [param near],
## the sphere is swept from there to [param center], so nothing in between is missed.
static func find(world: World3D, center: Vector3, radius: float, from: Vector3, exclude: Array[RID], near: Vector3 = Vector3.INF) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for body: Node3D in find_bodies(world, center, radius, from, DAMAGE_MASK, exclude, near):
		if Stats.find_in(body) != null:
			result.append(body)
	return result


## Returns every body on the given layers in the sphere that [param from] has a clear line to. For
## [param near] see [method find].
static func find_bodies(world: World3D, center: Vector3, radius: float, from: Vector3, mask: int, exclude: Array[RID], near: Vector3 = Vector3.INF) -> Array[Node3D]:
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	if near.is_finite() and near.distance_to(center) > 0.01:
		var capsule: CapsuleShape3D = CapsuleShape3D.new()
		capsule.radius = radius
		capsule.height = near.distance_to(center) + radius * 2.0
		query.shape = capsule
		query.transform = Transform3D(Basis(Quaternion(Vector3.UP, near.direction_to(center))), (near + center) * 0.5)
	else:
		var sphere: SphereShape3D = SphereShape3D.new()
		sphere.radius = radius
		query.shape = sphere
		query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = mask
	query.exclude = exclude
	var result: Array[Node3D] = []
	for hit: Dictionary in space.intersect_shape(query, MAX_RESULTS):
		var body: Node3D = hit["collider"] as Node3D
		if body != null and body not in result and _has_line(space, from, body, exclude):
			result.append(body)
	return result


## Middle of a body, for directions and lines of sight.
static func center_of(body: Node3D) -> Vector3:
	# Physics objects have their origin in the middle, everything else at the feet.
	return body.global_position if body is RigidBody3D else body.global_position + Vector3.UP * 0.6


static func _has_line(space: PhysicsDirectSpaceState3D, from: Vector3, body: Node3D, exclude: Array[RID]) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, center_of(body), WORLD_MASK, exclude)
	var hit: Dictionary = space.intersect_ray(ray)
	return hit.is_empty() or hit["collider"] == body

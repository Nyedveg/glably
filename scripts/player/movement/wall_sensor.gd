class_name WallSensor
extends RefCounted
## Finds near-vertical surfaces next to an airborne body and remembers the last contact.

const COMPASS_DIRECTIONS: int = 8
const MAX_CONTACTS: int = 4

## Horizontal normal of the last wall touched.
var normal: Vector3 = Vector3.ZERO
## A point on that wall.
var point: Vector3 = Vector3.ZERO
var time_since_contact: float = INF

var _ignored_normal: Vector3 = Vector3.ZERO
var _ignore_left: float = 0.0


## Returns true if a wall is being touched right now.
func is_touching() -> bool:
	return time_since_contact == 0.0


## Looks for a wall, trying [param preferred] (world XZ input) before other directions.
func update(body: CharacterBody3D, config: MovementConfig, preferred: Vector2, delta: float) -> void:
	_ignore_left = maxf(_ignore_left - delta, 0.0)
	time_since_contact += delta
	if preferred.length() > 0.1 and _probe(body, config, preferred.normalized()):
		return
	for i: int in COMPASS_DIRECTIONS:
		if _probe(body, config, Vector2.RIGHT.rotated(TAU * i / COMPASS_DIRECTIONS)):
			return


## Forgets the current contact and ignores walls facing the same way for a while.
func release(seconds: float) -> void:
	_ignored_normal = normal
	_ignore_left = seconds
	time_since_contact = INF


## Clears everything.
func reset() -> void:
	normal = Vector3.ZERO
	time_since_contact = INF
	_ignore_left = 0.0


func _probe(body: CharacterBody3D, config: MovementConfig, direction: Vector2) -> bool:
	var motion: Vector3 = Vector3(direction.x, 0.0, direction.y) * config.wall_probe_distance
	var collision: KinematicCollision3D = body.move_and_collide(motion, true, 0.001, false, MAX_CONTACTS)
	if collision == null:
		return false
	for i: int in collision.get_collision_count():
		# Invisible walls (a map's edge, a fence's wall, a flame wall) are not walls to jump off.
		var collider: CollisionObject3D = collision.get_collider(i) as CollisionObject3D
		if collider != null and (collider.collision_layer & HitQuery.WORLD_MASK) == 0:
			continue
		var candidate: Vector3 = collision.get_normal(i)
		if absf(candidate.y) > sin(deg_to_rad(config.wall_max_tilt)):
			continue
		var flat: Vector3 = Vector3(candidate.x, 0.0, candidate.z).normalized()
		if _ignore_left > 0.0 and flat.dot(_ignored_normal) > 0.7:
			continue
		normal = flat
		point = collision.get_position(i)
		time_since_contact = 0.0
		return true
	return false

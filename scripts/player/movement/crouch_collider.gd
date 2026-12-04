class_name CrouchCollider
extends RefCounted
## Resizes the player's capsule between standing and crouching, keeping the feet in place.

## Gap that keeps the stand-up check from hitting the floor and touching walls.
const SKIN: float = 0.03

var crouched: bool = false

var _body: CharacterBody3D
var _collider: CollisionShape3D
var _capsule: CapsuleShape3D
var _config: MovementConfig


func _init(body: CharacterBody3D, collider: CollisionShape3D, config: MovementConfig) -> void:
	_body = body
	_collider = collider
	_config = config
	# Own copy: resizing a shared shape would resize every player.
	_capsule = CapsuleShape3D.new()
	_collider.shape = _capsule
	_resize(_config.stand_height)


## Crouches at once, but only stands up if there is room.
func set_wanted(wants_crouch: bool) -> void:
	if wants_crouch:
		crouched = true
	elif crouched and _has_headroom():
		crouched = false
	_resize(_config.crouch_height if crouched else _config.stand_height)


## Crouches until there is room to stand, whatever the input.
func force() -> void:
	crouched = true
	_resize(_config.crouch_height)


## Crouches or stands as told, whatever the room: for a player shown from another machine.
func show(is_crouched: bool) -> void:
	crouched = is_crouched
	_resize(_config.crouch_height if crouched else _config.stand_height)


func _resize(height: float) -> void:
	var safe_height: float = maxf(height, _config.collider_radius * 2.0)
	if is_equal_approx(_capsule.height, safe_height) and is_equal_approx(_capsule.radius, _config.collider_radius):
		return
	_capsule.radius = _config.collider_radius
	_capsule.height = safe_height
	_collider.position = Vector3(0.0, safe_height * 0.5, 0.0)


func _has_headroom() -> bool:
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = _config.collider_radius - SKIN
	shape.height = _config.stand_height - SKIN * 2.0
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, _body.global_position + Vector3.UP * _config.stand_height * 0.5)
	query.collision_mask = _body.collision_mask
	query.exclude = [_body.get_rid()]
	return _body.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

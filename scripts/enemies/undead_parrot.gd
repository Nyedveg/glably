class_name UndeadParrot
extends Enemy
## An undead parrot: floats about over what is on the ground and pecks a little. They come five at a time
## ([member Enemy.bunch]) and spread round their target. Its origin flies at the height of feet, so that
## reach and sight count as for the others; its body hangs above that.

## How high its origin floats over the ground, and how much lower it comes to peck.
@export var float_height: float = 1.1
@export var peck_drop: float = 0.8
@export var climb_speed: float = 6.0
## How far from the middle of its target it places itself.
@export var spread: float = 1.0
@export var squawk: ChipSound = preload("res://resources/sounds/squawk.tres")

var _age: float = 0.0
var _turn: float = 0.0


func _ready() -> void:
	super()
	_turn = _random.randf() * TAU
	_age = _random.randf() * 10.0


## Round its target, each from its own side.
func _wish(target: Node3D) -> Vector2:
	if target == null:
		return super(target)
	var goal: Vector3 = target.global_position + Vector3(cos(_turn), 0.0, sin(_turn)) * spread
	var way: Vector2 = Vector2(goal.x - global_position.x, goal.z - global_position.z)
	return way.limit_length(1.0) if way.length() > 0.15 else Vector2.ZERO


## Straight over everything.
func _way_to(goal: Vector3) -> Vector2:
	return Vector2(goal.x - global_position.x, goal.z - global_position.z).normalized()


func _facing(target: Node3D, wish: Vector2) -> Vector2:
	return _flat_to(target).normalized() if target != null else wish


func _advance_hit(delta: float, target: Node3D) -> void:
	_age += delta
	if _hit_in < 0.0 and since_strike > 1.0 and target != null and _random.randf() < 0.002:
		WorldLink.sound(squawk, self)
	super(delta, target)
	if not _thrown:
		_float(target)


func _float(target: Node3D) -> void:
	var from: Vector3 = global_position + Vector3.UP * 1.0
	var ground: Dictionary = get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 12.0, HitQuery.WORLD_MASK, [get_rid()]))
	var under: float = ground["position"].y if not ground.is_empty() else (target.global_position.y if target != null else _post.y)
	var wanted: float = maxf(under, target.global_position.y if target != null else under) + float_height + sin(_age * 2.6) * 0.2
	if _hit_in >= 0.0:
		wanted -= peck_drop
	if is_on_wall():
		# Over what is in the way.
		wanted = global_position.y + 2.0
	velocity.y = clampf((wanted - global_position.y) * 5.0, -climb_speed, climb_speed)

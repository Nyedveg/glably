class_name SkeletonArcher
extends Enemy
## A skeleton with a bow: keeps its target at a distance, backing away when it comes close and coming
## nearer when it is far or out of sight, always facing it, and shoots arrows from there. It stands still
## to draw.

## It wants its target between these, in metres.
@export var near: float = 6.0
@export var far: float = 10.0
@export var arrow: ProjectileData = preload("res://resources/projectiles/arrow.tres")
## Where arrows leave: this high above its feet, and this far towards the target.
@export var draw_height: float = 1.1
@export var draw_forward: float = 0.4
## What its animator shows while it draws: empty for a bow, "bolt" for a caster's raised staff.
@export var pose_name: StringName = &""


func action_name() -> StringName:
	return pose_name


func _wish(target: Node3D) -> Vector2:
	if target == null:
		return super(target)
	if _hit_in >= 0.0:
		return Vector2.ZERO
	var way: Vector2 = _flat_to(target)
	if way.length() > far or not _can_see(target):
		return _way_to(target.global_position)
	return -way.normalized() if way.length() < near else Vector2.ZERO


func _facing(target: Node3D, wish: Vector2) -> Vector2:
	return _flat_to(target).normalized() if target != null else wish


## Draws for [member Enemy.windup] when its target is in range, then shoots if it still sees it.
func _advance_hit(delta: float, target: Node3D) -> void:
	if _hit_in >= 0.0:
		_hit_in -= delta
		if _hit_in < 0.0:
			since_strike = 0.0
		if _hit_in < 0.0 and target != null and _can_see(target):
			_shoot(target)
	elif target != null and _wait <= 0.0 and _flat_to(target).length() <= far + 2.0 and _can_see(target):
		_wait = interval
		_hit_in = windup


func _shoot(target: Node3D) -> void:
	var ahead: Vector2 = _flat_to(target).normalized()
	var from: Vector3 = global_position + Vector3(ahead.x, 0.0, ahead.y) * draw_forward + Vector3.UP * draw_height
	var direction: Vector3 = (HitQuery.center_of(target) - from).normalized()
	var hit: Hit = Hit.make(damage, arrow.damage_type, from, self)
	Projectile.launch(get_parent(), arrow, from, from, direction, self, hit)

class_name SkeletonMusketeer
extends SkeletonArcher
## A skeleton with a musket: keeps far from its target, then stands and aims for [constant Telegraph.TIME]
## while a red line ([AimLine]) shows where it will shoot. The line follows its target and stays where it is
## for the last [member lock_time]: the moment to step aside. The shot goes where the line lies.

## The last seconds of its aiming it no longer follows its target.
@export var lock_time: float = 0.25
@export var shot_sound: ChipSound = preload("res://resources/sounds/gun.tres")

## Where it aims, in the world.
var aim: Vector3 = Vector3.ZERO
## The way the shot takes as it was traced last.
var _way: PackedVector3Array = []
## Only looks.
var _line: AimLine


func _advance_hit(delta: float, target: Node3D) -> void:
	if _hit_in >= 0.0:
		_hit_in -= delta
		if target != null and _hit_in > lock_time and _can_see(target):
			aim = _aim_at(target)
		if _hit_in < 0.0:
			since_strike = 0.0
			_fire()
		_show_line()
	elif target != null and _wait <= 0.0 and _flat_to(target).length() <= far + 2.0 and _can_see(target):
		_wait = interval
		_hit_in = windup
		aim = _aim_at(target)
		_line = AimLine.warn(get_parent(), windup)
		_show_line()


## While it aims it faces where it aims, also once that no longer moves.
func _facing(target: Node3D, wish: Vector2) -> Vector2:
	if _hit_in >= 0.0:
		return Vector2(aim.x - global_position.x, aim.z - global_position.z).normalized()
	return super(target, wish)


func _cancel() -> void:
	super()
	if is_instance_valid(_line):
		_line.queue_free()
	_line = null


## Where it aims goes along as a way from its feet, which half precision is enough for.
func net_values() -> PackedFloat32Array:
	var values: PackedFloat32Array = super()
	var way: Vector3 = aim - global_position
	values.append_array([way.x, way.y, way.z])
	return values


func take_net_values(values: PackedFloat32Array) -> void:
	super(values)
	if values.size() >= VALUES + 3:
		aim = global_position + Vector3(values[VALUES], values[VALUES + 1], values[VALUES + 2])


func follow(_delta: float) -> void:
	if _hit_in < 0.0 or is_down():
		_cancel()
	elif not is_instance_valid(_line):
		# A little longer: it goes with the shot, and may not be over before that is heard of.
		_line = AimLine.warn(get_parent(), _hit_in + 0.1)
	_show_line()


func _exit_tree() -> void:
	if is_instance_valid(_line):
		_line.queue_free()


## Where the shot leaves.
func _muzzle() -> Vector3:
	var ahead: Vector2 = Vector2(aim.x - global_position.x, aim.z - global_position.z).normalized()
	return global_position + Vector3(ahead.x, 0.0, ahead.y) * draw_forward + Vector3.UP * draw_height


## Hook: the point of a target it aims at.
func _aim_at(target: Node3D) -> Vector3:
	return HitQuery.center_of(target)


## Hook: the way the shot takes now, for the line: to whatever solid is in it.
func _way_of_shot() -> PackedVector3Array:
	var from: Vector3 = _muzzle()
	var end: Vector3 = from + from.direction_to(aim) * arrow.reach
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, end, HitQuery.WORLD_MASK, [get_rid()]))
	return PackedVector3Array([from, end if wall.is_empty() else wall["position"]])


## Hook: shoots where it aims.
func _fire() -> void:
	var from: Vector3 = _muzzle()
	Projectile.launch(get_parent(), arrow, from, from, from.direction_to(aim), self, Hit.make(damage, arrow.damage_type, from, self))
	WorldLink.sound_at(shot_sound, get_parent(), from)


func _show_line() -> void:
	if is_instance_valid(_line):
		_way = _way_of_shot()
		_line.set_points(_way)

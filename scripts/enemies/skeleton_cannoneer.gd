class_name SkeletonCannoneer
extends SkeletonMusketeer
## A skeleton with a cannon under its arm: slow, and far off. It aims like the musketeer, but the line is the
## arc its ball will fly ([AimLine]), with a red circle where that ends ([Telegraph]). The ball bursts on
## whatever it meets first.

var _circle: Telegraph
## The line it belongs to: one circle for each.
var _circled: int = 0


func _advance_hit(delta: float, target: Node3D) -> void:
	super(delta, target)
	_show_circle()


func follow(delta: float) -> void:
	super(delta)
	_show_circle()


func _show_circle() -> void:
	if is_instance_valid(_line) and _line.get_instance_id() != _circled:
		_circled = _line.get_instance_id()
		_circle = Telegraph.circle(get_parent(), _landing(), arrow.explosion_radius, _line.time)
	if is_instance_valid(_circle):
		_circle.global_position = _landing()


func _cancel() -> void:
	super()
	if is_instance_valid(_circle):
		_circle.queue_free()
	_circle = null


func _exit_tree() -> void:
	super()
	if is_instance_valid(_circle):
		_circle.queue_free()


## At the feet, so a miss still bursts beside them.
func _aim_at(target: Node3D) -> Vector3:
	return target.global_position + Vector3.UP * 0.2


## Steps like the [Projectile] will, so the ball follows the line.
func _way_of_shot() -> PackedVector3Array:
	var step: float = 1.0 / Engine.physics_ticks_per_second
	var at: Vector3 = _muzzle()
	var speed_now: Vector3 = _throw() * arrow.speed
	var points: PackedVector3Array = [at]
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for tick: int in int(arrow.lifetime / step):
		speed_now += Vector3.DOWN * arrow.gravity * step
		var next: Vector3 = at + speed_now * step
		var wall: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at, next, HitQuery.WORLD_MASK, [get_rid()]))
		if not wall.is_empty():
			points.append(wall["position"])
			break
		at = next
		# Every third is enough for a smooth arc.
		if tick % 3 == 2:
			points.append(at)
	return points


func _fire() -> void:
	var from: Vector3 = _muzzle()
	Projectile.launch(get_parent(), arrow, from, from, _throw(), self, Hit.make(damage, arrow.damage_type, from, self))
	WorldLink.sound_at(shot_sound, get_parent(), from)


func _landing() -> Vector3:
	return _way[_way.size() - 1]


## The direction that lands the ball where it aims at its speed: the flat one of the two, or as far as it goes.
func _throw() -> Vector3:
	var from: Vector3 = _muzzle()
	var flat: Vector3 = (aim - from) * Vector3(1.0, 0.0, 1.0)
	var distance: float = maxf(flat.length(), 0.01)
	var climb: float = aim.y - from.y
	var speed_2: float = arrow.speed * arrow.speed
	var root: float = speed_2 * speed_2 - arrow.gravity * (arrow.gravity * distance * distance + 2.0 * climb * speed_2)
	var slope: float = 1.0 if root < 0.0 else (speed_2 - sqrt(root)) / (arrow.gravity * distance)
	return (flat / distance + Vector3.UP * slope).normalized()

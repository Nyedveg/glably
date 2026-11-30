class_name Strawman
extends CharacterBody3D
## Simple enemy for trying things out (also the Big Ooze, a boss): walks to the nearest player it sees, hits it, and goes back to its
## place when there is none. Comes back some time after it is knocked out.

@export var speed: float = 3.2
@export var sight: float = 12.0
## Metres from the middle of its body.
@export var reach: float = 1.5
@export var damage: float = 8.0
## Seconds between two hits, and before a hit lands.
@export var interval: float = 1.3
@export var windup: float = 0.35
@export var gravity: float = 32.0
@export var recover_time: float = 6.0
## Slows down this much after being thrown, in m/s per second.
@export var braking: float = 22.0
## Speed its hits throw the target away with. 0 for none.
@export var knockback: float = 0.0

var _post: Vector3 = Vector3.ZERO
var _wait: float = 0.0
## Seconds until a hit that has begun lands. Negative for none.
var _hit_in: float = -1.0
var _recover_left: float = 0.0
var _thrown: bool = false
var _swing: float = 0.0

@onready var _stats: Stats = $Stats
@onready var _pivot: Node3D = $Pivot


func _ready() -> void:
	add_to_group(MapView.TARGET_GROUP)
	_post = global_position
	_stats.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if _recover_left > 0.0:
		_recover(delta)
		return
	_wait = maxf(_wait - delta, 0.0)
	var statuses: Statuses = Statuses.find_in(self)
	var is_stunned: bool = statuses != null and statuses.is_stunned()
	if is_stunned:
		# Stands still and drops a hit it began, but can still be thrown.
		_hit_in = -1.0
	var target: Player = null if is_stunned else _find_target()
	_advance_hit(delta, target)
	var wish: Vector2 = Vector2.ZERO if is_stunned else _wish(target)
	var flat: Vector2 = Vector2(velocity.x, velocity.z)
	if _thrown:
		flat = flat.move_toward(Vector2.ZERO, braking * delta * (1.0 if is_on_floor() else 0.2))
		_thrown = not is_on_floor() or flat.length() > speed
	else:
		flat = flat.move_toward(wish * speed * _stats.total_move_speed(), braking * delta)
	velocity = Vector3(flat.x, velocity.y - gravity * delta, flat.y)
	if wish != Vector2.ZERO:
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, atan2(-wish.x, -wish.y), minf(10.0 * delta, 1.0))
	move_and_slide()


func _process(delta: float) -> void:
	_swing = maxf(_swing - delta * 4.0, 0.0)
	var lean: float = 1.4 if _stats.is_dead() else -0.5 * _swing
	_pivot.rotation.x = lerpf(_pivot.rotation.x, lean, 1.0 - exp(-12.0 * delta))


## Thrown by an explosion or a push.
func throw(push: Vector3) -> void:
	velocity += push
	_thrown = true
	_hit_in = -1.0


## Whoever taunted it, else the nearest player it can see. Invisible ones are lost.
func _find_target() -> Player:
	var statuses: Statuses = Statuses.find_in(self)
	var taunter: Player = statuses.taunter() as Player if statuses != null else null
	if taunter != null and not taunter.statuses.is_invisible():
		return taunter
	var best: Player = null
	var best_distance: float = sight
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var player: Player = node as Player
		var distance: float = global_position.distance_to(player.global_position)
		if distance <= best_distance and not player.stats.is_dead() and not player.statuses.is_invisible() and _can_see(player):
			best = player
			best_distance = distance
	return best


func _can_see(player: Player) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(HitQuery.center_of(self), HitQuery.center_of(player), HitQuery.WORLD_MASK, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Direction to walk in: to the target, or back.
func _wish(target: Player) -> Vector2:
	var goal: Vector3 = target.global_position if target != null else _post
	var way: Vector2 = Vector2(goal.x - global_position.x, goal.z - global_position.z)
	var near: float = reach * 0.75 if target != null else 0.4
	return way.normalized() if way.length() > near and _hit_in < 0.0 else Vector2.ZERO


func _advance_hit(delta: float, target: Player) -> void:
	if _hit_in >= 0.0:
		_hit_in -= delta
		if _hit_in < 0.0 and target != null and global_position.distance_to(target.global_position) <= reach * 1.2:
			target.stats.take_hit(Hit.make(damage, DamageType.Kind.PHYSICAL, HitQuery.center_of(self), self))
			if knockback > 0.0:
				var away: Vector3 = (target.global_position - global_position) * Vector3(1.0, 0.0, 1.0)
				Knockback.push(target, away.normalized() * knockback + Vector3.UP * knockback * 0.45)
	elif target != null and _wait <= 0.0 and global_position.distance_to(target.global_position) <= reach:
		_wait = interval
		_hit_in = windup
		_swing = 1.0


func _on_died() -> void:
	_recover_left = recover_time
	_hit_in = -1.0


func _recover(delta: float) -> void:
	_recover_left -= delta
	velocity = Vector3(0.0, velocity.y - gravity * delta, 0.0)
	move_and_slide()
	if _recover_left <= 0.0:
		global_position = _post
		velocity = Vector3.ZERO
		reset_physics_interpolation()
		_stats.reset()

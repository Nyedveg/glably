class_name LaneGhost
extends Node3D
## A ghost guarding a lane between two shelves, as in the urn crypt. It drifts up and down the lane, and
## while a player stands in it (between its ends, within [member half_width] of its middle and lower than
## [member height]) it goes for them along it, a little slower than a walk. Round a corner or up on a
## shelf they are out of its lane: it gives up and drifts on. Touching hurts and throws, once every
## [member hit_interval]. It cannot be hurt, and nothing aims at it (it has no [Stats]).
##
## With friends every machine has its own, which hits only whom that one decides about; the host's says how far it
## is whenever it finds or loses someone.
##
## The lane runs from this node along its -Z. Where the ghost is ([member along]) moves in the physics
## tick, without chance; its [member body] shows it on [PoseClock] frames.

@export var length: float = 11.0
@export var half_width: float = 1.3
## Feet higher than this (on the shelves) are out of its reach.
@export var height: float = 2.4
@export var patrol_speed: float = 2.0
## A walk is 7 m/s: a player who runs keeps ahead.
@export var chase_speed: float = 6.0
@export var damage: float = 35.0
@export var damage_type: DamageType.Kind = DamageType.Kind.ARCANE
@export var throw_speed: float = 11.0
## How near the middle of a player its middle must come to hit.
@export var reach: float = 1.0
@export var hit_interval: float = 1.0
## Where along the lane it starts.
@export var start: float = 0.0
## Its middle's height above the lane.
@export var hover_height: float = 1.0
@export var body: Node3D
@export var calm_eyes: Node3D
@export var angry_eyes: Node3D
@export var bob_height: float = 0.12

## How far along the lane it is, and whom it chases (null while it drifts).
var along: float = 0.0
var target: Node3D

## +1 toward the far end, -1 back.
var _heading: float = 1.0
var _hit_left: float = 0.0
var _age: float = 0.0


func _ready() -> void:
	along = clampf(start, 0.0, length)
	add_to_group(WorldLink.STATE_GROUP)


func _physics_process(delta: float) -> void:
	_hit_left = maxf(_hit_left - delta, 0.0)
	var before: Node3D = target if is_instance_valid(target) else null
	target = _prey_in_lane()
	if target != before:
		WorldLink.tell_state(self)
	if target != null:
		var goal: float = clampf(-to_local(target.global_position).z, 0.0, length)
		if not is_equal_approx(goal, along):
			_heading = signf(goal - along)
		along = move_toward(along, goal, chase_speed * delta)
		if _hit_left <= 0.0 and middle().distance_to(HitQuery.center_of(target)) <= reach:
			_strike(target)
		return
	along += _heading * patrol_speed * delta
	if along >= length:
		along = length
		_heading = -1.0
	elif along <= 0.0:
		along = 0.0
		_heading = 1.0


func net_state() -> Array:
	return [along, _heading]


func take_net_state(state: Array) -> void:
	if NetCheck.fits(state, [TYPE_FLOAT, TYPE_FLOAT]):
		along = clampf(state[0], 0.0, length)
		_heading = 1.0 if state[1] > 0.0 else -1.0


## Where its middle is, in the world.
func middle() -> Vector3:
	return to_global(Vector3(0.0, hover_height, -along))


## Returns true if a point is in its lane: between the ends, within the half-width, below the shelf tops.
func is_in_lane(point: Vector3) -> bool:
	var local: Vector3 = to_local(point)
	return absf(local.x) <= half_width and -local.z >= 0.0 and -local.z <= length and local.y < height


func _process(delta: float) -> void:
	_age += delta
	if not PoseClock.advance(delta):
		return
	body.position = Vector3(0.0, hover_height + absf(sin(_age * 2.2)) * bob_height, -along)
	# The model faces +Z: turned round while it goes toward the far end.
	body.rotation.y = PI if _heading > 0.0 else 0.0
	calm_eyes.visible = target == null
	angry_eyes.visible = target != null


## The player or familiar in the lane nearest to it, who is up and can be seen; null for none.
func _prey_in_lane() -> Node3D:
	var best: Node3D = null
	var best_gap: float = INF
	for node: Node in get_tree().get_nodes_in_group(Enemy.PREY):
		var prey: Node3D = node as Node3D
		if not Enemy.is_fair(prey) or not is_in_lane(prey.global_position):
			continue
		var gap: float = absf(-to_local(prey.global_position).z - along)
		if gap < best_gap:
			best = prey
			best_gap = gap
	return best


func _strike(victim: Node3D) -> void:
	_hit_left = hit_interval
	var from: Vector3 = middle()
	Stats.find_in(victim).take_hit(Hit.make(damage, damage_type, from, self))
	var away: Vector3 = victim.global_position - from
	away.y = 0.0
	if away.length() < 0.01:
		away = global_basis * Vector3(0.0, 0.0, -_heading)
	Knockback.push(victim, away.normalized() * throw_speed + Vector3.UP * throw_speed * 0.4, false)

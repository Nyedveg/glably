class_name Knockback
extends RefCounted
## Pushes players and physics objects away from a point.

## Share of the push that always goes up, so things leave the ground.
const LIFT: float = 0.4
## Explosions push as if they happened this far below, which makes them throw things up.
const DEPTH: float = 0.5
## Share of the push left at the edge.
const EDGE: float = 0.35
const MAX_SPEED: float = 28.0
## How much physics objects start to spin.
const SPIN: float = 0.6


## Pushes everything around a point, whatever team it is on. The one who caused it is pushed
## as well, unless excluded. [param sends]: see [method push].
static func explode(world: World3D, point: Vector3, radius: float, speed: float, exclude: Array[RID] = [], sends: bool = true) -> void:
	if speed <= 0.0:
		return
	for body: Node3D in HitQuery.find_bodies(world, point, radius, point, HitQuery.PUSH_MASK, exclude):
		push(body, velocity_for(HitQuery.center_of(body) - point, radius, speed), sends)


## Velocity gained at an offset from the centre of an explosion.
static func velocity_for(offset: Vector3, radius: float, speed: float) -> Vector3:
	var share: float = clampf(maxf(offset.length() - 0.6, 0.0) / radius, 0.0, 1.0)
	var strength: float = speed * lerpf(1.0, EDGE, share)
	var velocity: Vector3 = (offset + Vector3.UP * DEPTH).normalized() * strength
	velocity.y = maxf(velocity.y, strength * LIFT)
	return velocity.limit_length(MAX_SPEED)


## Throws a body so that it lands at [param target] after about [param time] seconds, whatever it
## was doing before. Chains and hooks use it.
static func throw_to(body: Node3D, target: Vector3, time: float) -> void:
	if not NetSession.decides(body):
		WorldLink.ask(body, &"throw", [target, time])
		return
	var wanted: Vector3 = (target - body.global_position) / time + Vector3.UP * gravity_of(body) * time * 0.5
	push(body, wanted.limit_length(MAX_SPEED) - velocity_of(body))


## Downward acceleration of something that can be pushed, or 0.
static func gravity_of(body: Node3D) -> float:
	if body is Player:
		return (body as Player).movement.config.gravity
	if body is Enemy:
		return (body as Enemy).gravity
	if body is RigidBody3D:
		var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
		return gravity * (body as RigidBody3D).gravity_scale
	return 0.0


## Velocity of something that can be pushed, or zero.
static func velocity_of(body: Node3D) -> Vector3:
	if body is CharacterBody3D:
		return (body as CharacterBody3D).velocity
	if body is RigidBody3D:
		return (body as RigidBody3D).linear_velocity
	return Vector3.ZERO


## Adds velocity to a player, an enemy or a physics object. Anything else stays where it is. Worn effects may
## only make a push stronger. What another machine decides about is pushed there: it is asked to, unless
## every machine does this same push itself ([param sends] is off), like for a fireball of an enemy.
static func push(body: Node3D, velocity: Vector3, sends: bool = true) -> void:
	if not (body is Player or body is Enemy or body is RigidBody3D):
		return
	if not NetSession.decides(body):
		if sends:
			WorldLink.ask(body, &"push", [velocity])
		return
	if body is Player:
		var player: Player = body as Player
		player.movement.motor.queue_impulse(velocity * player.effects.push_factor())
	elif body is Enemy:
		(body as Enemy).throw(velocity)
	elif body is RigidBody3D:
		var rigid: RigidBody3D = body as RigidBody3D
		rigid.apply_central_impulse(velocity * rigid.mass)
		rigid.apply_torque_impulse(Vector3.UP.cross(velocity) * rigid.mass * SPIN * 0.2)

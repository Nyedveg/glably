class_name Projectile
extends Node3D
## Something that was shot or thrown. Moves in the physics tick with a swept test, so it
## cannot pass through thin walls.

signal impacted(point: Vector3, victims: Array[Node3D])

## Physics layers 1 (world), 2 (players) and 4 (hittable).
const COLLISION_MASK: int = 1 | 2 | 8
## Seconds a piece of the trail is seen, and its width per metre of radius. Only looks.
const TRAIL_TIME: float = 0.1
const TRAIL_WIDTH: float = 0.6
## The bang of a shockwave is lighter than an explosion's. Only sound.
const SHOCKWAVE_PITCH: float = 1.4

var data: ProjectileData
var velocity: Vector3 = Vector3.ZERO

## What a direct hit does. Explosions do less further out.
var _hit: Hit
var _exclude: Array[RID] = []
var _time_left: float = 0.0
var _shape: SphereShape3D = SphereShape3D.new()
var _tether: MeshInstance3D
## Seconds the line stays after a hook landed, while something is pulled along it.
var _holding: float = 0.0
## What was hit and is pulled to the shooter; the line follows it. Null for a hook that pulls the
## shooter, whose line stays where it landed.
var _held: Node3D
## Targets it already passed through, see [member ProjectileData.pierce].
var _pierced: int = 0
## Looks only; stays behind to fade when it is gone.
var _trail: Streak
## What a homing shot flies at.
var _target: Node3D
## Where it was shot from, for its falloff (see [method ProjectileData.falloff_at]).
var _start: Vector3 = Vector3.ZERO
## A copy of a friend's shot, only shown: what it does is worked out on their machine.
var _is_shown: bool = false
## Shot by something of the world: every machine has a copy, which only does something to what that one decides
## about.
var _is_worlds: bool = false


## Sends a projectile from [param start] through [param muzzle] and on along
## [param direction]. Never hits the shooter. Without a [param hit] it does the damage of its
## definition. Friends launch a copy of it ([param is_copy], see [method WorldLink.play_shot]).
static func launch(parent: Node, projectile_data: ProjectileData, start: Vector3, muzzle: Vector3, direction: Vector3, shooter: CollisionObject3D, hit: Hit = null, is_copy: bool = false) -> Projectile:
	var projectile: Projectile = Projectile.new()
	projectile.data = projectile_data
	projectile.velocity = direction.normalized() * projectile_data.speed
	projectile._time_left = projectile_data.lifetime
	projectile._shape.radius = projectile_data.radius
	projectile._exclude = [shooter.get_rid()]
	projectile._hit = hit if hit != null else Hit.make(projectile_data.damage, projectile_data.damage_type, start, shooter)
	projectile._start = start
	projectile._is_worlds = not projectile._hit.attacker is Player
	projectile._is_shown = is_copy and not projectile._is_worlds
	if not is_copy:
		WorldLink.tell_shot(projectile_data, start, muzzle, direction, shooter, projectile._hit)
	if projectile_data.model != null:
		projectile.add_child(projectile_data.model.instantiate())
	if projectile_data.tether:
		projectile._add_tether()
	parent.add_child(projectile)
	projectile.global_position = start
	projectile._face(direction)
	# The way to the muzzle counts too, so shots cannot start inside or behind a wall.
	projectile._sweep(muzzle - start)
	# But it is drawn from the muzzle on.
	projectile.reset_physics_interpolation()
	if projectile_data.trail_color.a > 0.0 and not projectile.is_queued_for_deletion():
		projectile._add_trail()
	projectile._process(0.0)
	if projectile_data.hitscan and not projectile.is_queued_for_deletion():
		projectile._sweep(direction.normalized() * projectile_data.reach)
		if not projectile.is_queued_for_deletion():
			projectile._impact(projectile.global_position, null, true)
	return projectile


func _physics_process(delta: float) -> void:
	if _holding > 0.0:
		_holding -= delta
		if is_instance_valid(_held):
			global_position = HitQuery.center_of(_held)
		if _holding <= 0.0:
			queue_free()
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_impact(global_position, null, true)
		return
	velocity += Vector3.DOWN * data.gravity * delta
	if data.homing > 0.0:
		_home(delta)
	_face(velocity)
	_sweep(velocity * delta)


## The hit as it lands at [param point]: less the further it flew.
func _fallen(point: Vector3) -> Hit:
	return _hit.with(_hit.amount * data.falloff_at(point.distance_to(_start)), _hit.source)


## Turns towards the target, choosing the nearest enemy in sight when there is none, at the same speed.
func _home(delta: float) -> void:
	if not is_instance_valid(_target) or not _can_home_on(_target):
		_target = _nearest_enemy()
	if _target == null:
		return
	var wanted: Vector3 = HitQuery.center_of(_target) - global_position
	var angle: float = velocity.angle_to(wanted)
	var axis: Vector3 = velocity.cross(wanted)
	if angle < 0.001 or axis.length() < 0.0001:
		return
	velocity = velocity.rotated(axis.normalized(), minf(angle, data.homing * delta))


func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	var best_distance: float = INF
	for body: Node3D in HitQuery.find(get_world_3d(), global_position, data.homing_range, global_position, _exclude):
		var stats: Stats = Stats.find_in(body)
		var distance: float = body.global_position.distance_to(global_position)
		if _can_home_on(body) and not stats.is_ally(_hit.team) and distance < best_distance:
			best = body
			best_distance = distance
	return best


## Returns true for a target a homing shot may follow: there, up, not invisible, and no pot or
## tombstone (those are left to whoever means to break them).
func _can_home_on(body: Node3D) -> bool:
	if body is Breakable or Stats.find_in(body) == null or Stats.find_in(body).is_dead():
		return false
	var statuses: Statuses = Statuses.find_in(body)
	return statuses == null or not statuses.is_invisible()


func _hurt(victim: Node3D, hit: Hit) -> void:
	if not _is_shown:
		Stats.find_in(victim).take_hit(hit)


func _sweep(motion: Vector3) -> void:
	if is_queued_for_deletion() or motion.is_zero_approx():
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _shape
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	query.motion = motion
	query.collision_mask = COLLISION_MASK
	query.exclude = _exclude
	var from: Vector3 = global_position
	var fractions: PackedFloat32Array = space.cast_motion(query)
	# The sweep of the sphere can miss a character's capsule on a long step; a ray along the middle
	# cannot, so it decides when the sphere found nothing.
	var ray: Dictionary = {}
	if fractions[1] >= 1.0:
		ray = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + motion, COLLISION_MASK, _exclude))
		if not ray.is_empty():
			var share: float = from.distance_to(ray["position"]) / motion.length()
			fractions = PackedFloat32Array([maxf(share - 0.01, 0.0), share])
	global_position = from + motion * fractions[0]
	if fractions[1] >= 1.0:
		return
	var victim: Node3D = null
	if not ray.is_empty():
		victim = ray["collider"] as Node3D
	else:
		# Look where it first touches to learn what was hit. On long sweeps, like hitscan shots, the
		# safe point can be a hand's width short of it.
		query.transform.origin = from + motion * fractions[1] + motion.normalized() * 0.02
		query.motion = Vector3.ZERO
		var rest: Dictionary = space.get_rest_info(query)
		if not rest.is_empty():
			victim = instance_from_id(rest["collider_id"]) as Node3D
	if victim is Enemy and _is_friend(victim):
		# Enemies shoot through each other, like casters in a ring or archers behind swordsmen. Players'
		# shots still meet allies: a fireball throws them and a chain pulls them.
		_exclude.append((victim as CollisionObject3D).get_rid())
		_sweep(from + motion - global_position)
		return
	if _pierced < data.pierce and victim is CollisionObject3D and Stats.find_in(victim) != null:
		# Through it, hitting it once, and on along the rest of the way.
		_pierced += 1
		_exclude.append((victim as CollisionObject3D).get_rid())
		_hurt(victim, _fallen(global_position))
		_sweep(from + motion - global_position)
		return
	_impact(global_position, victim)


func _is_friend(body: Node3D) -> bool:
	var stats: Stats = Stats.find_in(body)
	return stats != null and stats.is_ally(_hit.team)


func _process(_delta: float) -> void:
	if _trail != null:
		_trail.add_facing(get_global_transform_interpolated().origin, data.radius * TRAIL_WIDTH)
	var shooter: Node3D = _hit.attacker if is_instance_valid(_hit.attacker) else null
	if _tether == null or shooter == null:
		return
	var from: Vector3 = shooter.get_global_transform_interpolated().origin + Vector3.UP * CombatController.CENTER_HEIGHT
	var to: Vector3 = get_global_transform_interpolated().origin
	if from.distance_to(to) > 0.05:
		# Stretched along its own length: the box is one metre along its local Z.
		var along: Basis = Basis.looking_at(to - from, _up_for(to - from)) * Basis.from_scale(Vector3(1.0, 1.0, from.distance_to(to)))
		_tether.global_transform = Transform3D(along, (from + to) * 0.5)
		_tether.visible = true


func _impact(point: Vector3, direct: Node3D, is_timeout: bool = false) -> void:
	var victims: Array[Node3D] = []
	var pull: float = 0.0
	if not is_timeout:
		pull = _hook(point, direct)
	if data.explosion_radius > 0.0:
		victims = HitQuery.find(get_world_3d(), point, data.explosion_radius, point, _exclude)
		for victim: Node3D in victims:
			_hurt(victim, _hit.with(_hit.amount * _explosion_share(point, victim) * data.falloff_at(point.distance_to(_start)), point))
		if not _is_shown:
			Knockback.explode(get_world_3d(), point, data.explosion_radius, data.knockback, [], not _is_worlds)
		if data.shockwave:
			Pulse.spawn(get_parent(), point, data.explosion_radius, data.colors[1] if data.colors.size() > 1 else Color.WHITE)
			Explosion.sound().play_at(get_parent(), point, SHOCKWAVE_PITCH)
		else:
			Explosion.spawn(get_parent(), point, data.explosion_radius, data.colors)
	elif direct != null and Stats.find_in(direct) != null:
		victims.append(direct)
		_hurt(direct, _fallen(point))
	elif not is_timeout:
		# A shot in a wall or the floor. What has Stats shows its own impact, see HitSounds.
		var surface: Dictionary = _surface(point)
		var at: Vector3 = surface.get("position", point)
		if data.hitscan:
			Impact.spawn(get_parent(), at, _hit.source, DamageType.COLORS[_hit.type], false)
		# Not in what moves, like a crate.
		if data.stick_time > 0.0 and direct is StaticBody3D and not surface.is_empty():
			StuckShot.leave(get_parent(), data, global_transform, at, surface["normal"])
	if _trail != null:
		_trail.add_facing(point, data.radius * TRAIL_WIDTH)
	if data.zone != null:
		GroundZone.spawn(get_parent() as Node3D, data.zone, point, _hit, _is_shown)
	impacted.emit(point, victims)
	if pull > 0.0 and _tether != null:
		# The line stays until the pull is over.
		_holding = pull
		global_position = point
		return
	queue_free()


## Where a shot that stopped at [param point] touches what stopped it, as a ray hit (position and
## normal), or empty. The sweep of a long shot stops up to a hand's width short, which an impact on a
## wall would show.
func _surface(point: Vector3) -> Dictionary:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(point, point + velocity.normalized() * 0.6, COLLISION_MASK, _exclude)
	return get_world_3d().direct_space_state.intersect_ray(ray)


## Returns true while the line of a hook still holds after landing.
func is_holding() -> bool:
	return _holding > 0.0


## Pulls what it hit to the shooter, or the shooter to where it landed. Returns how long the pull
## takes, 0 for none.
func _hook(point: Vector3, direct: Node3D) -> float:
	var shooter: Node3D = _hit.attacker if is_instance_valid(_hit.attacker) else null
	if shooter == null:
		return 0.0
	if data.pull_time > 0.0 and direct != null:
		var away: Vector3 = (direct.global_position - shooter.global_position) * Vector3(1.0, 0.0, 1.0)
		if not _is_shown:
			Knockback.throw_to(direct, shooter.global_position + away.normalized() * 1.4, data.pull_time)
		_held = direct
		return data.pull_time
	if data.hook_speed > 0.0:
		var back: Vector3 = -velocity.normalized() * 0.7
		var feet: Vector3 = point + back + Vector3.DOWN * 0.5
		var time: float = clampf(shooter.global_position.distance_to(feet) / data.hook_speed, 0.25, 0.7)
		if _is_shown:
			return time
		Knockback.throw_to(shooter, feet, time)
		var statuses: Statuses = Statuses.find_in(shooter)
		if data.hook_status != null and statuses != null:
			statuses.apply(data.hook_status, shooter)
		return time
	return 0.0


func _add_trail() -> void:
	_trail = Streak.new()
	_trail.color = data.trail_color
	_trail.fade_time = TRAIL_TIME
	_trail.max_points = 24
	get_parent().add_child(_trail)


func _exit_tree() -> void:
	# The trail fades out after it is gone.
	if is_instance_valid(_trail) and _trail.is_inside_tree():
		_trail.get_tree().create_timer(TRAIL_TIME).timeout.connect(_trail.queue_free)


func _add_tether() -> void:
	# One metre along Z, stretched to the length every frame.
	var line: BoxMesh = BoxMesh.new()
	line.size = Vector3(0.05, 0.05, 1.0)
	line.material = load("res://resources/materials/iron.tres") as Material
	_tether = MeshInstance3D.new()
	_tether.mesh = line
	_tether.top_level = true
	_tether.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_tether.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Hidden until it is stretched between the two for the first time.
	_tether.visible = false
	add_child(_tether)


## Full damage up close, [member ProjectileData.edge_damage] of it at the edge.
func _explosion_share(point: Vector3, victim: Node3D) -> float:
	var distance: float = maxf(point.distance_to(HitQuery.center_of(victim)) - 0.6, 0.0)
	var share: float = clampf(distance / data.explosion_radius, 0.0, 1.0)
	return lerpf(1.0, data.edge_damage, share)


func _face(direction: Vector3) -> void:
	if direction.is_zero_approx():
		return
	global_basis = Basis.looking_at(direction, _up_for(direction))


## An up that is not along [param direction].
static func _up_for(direction: Vector3) -> Vector3:
	return Vector3.UP if absf(direction.normalized().y) < 0.99 else Vector3.RIGHT

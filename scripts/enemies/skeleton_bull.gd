class_name SkeletonBull
extends Enemy
## A skeleton bull: walks up to its target, stops and paws the ground, growling, then charges in a straight
## line. The pawing is its warning, as long as every other ([constant Telegraph.TIME]).
## A player in its way takes a hit and is thrown, and is stunned if that throw ends against a wall within
## [member thrown_window]. Charging into a wall without hitting anyone stuns the bull itself.

enum Phase { WALK, PAW, CHARGE, REST }

@export_group("Charge")
## Charges at targets this near that it can see.
@export var charge_range: float = 12.0
@export var paw_time: float = Telegraph.TIME
@export var charge_speed: float = 14.0
@export var charge_time: float = 1.2
## Gets up to charging speed this fast, in m/s per second.
@export var charge_braking: float = 90.0
## Seconds it stands after a charge.
@export var rest_time: float = 1.0
@export var charge_damage: float = 15.0
## Speed a charge throws a player away with, and the share of it upwards.
@export var charge_knockback: float = 16.0
@export var charge_lift: float = 0.45
@export var stun: StatusData = preload("res://resources/statuses/stunned.tres")
## Seconds of stun for the bull when it runs into a wall, and for a player it threw into one.
@export var wall_stun: float = 2.5
@export var thrown_stun: float = 1.5
## Seconds after a throw in which a wall still stuns the player.
@export var thrown_window: float = 0.6
## Only sounds: pawing, setting off, hitting someone and running into a wall.
@export var growl_sound: ChipSound = preload("res://resources/sounds/bull_growl.tres")
@export var bellow_sound: ChipSound = preload("res://resources/sounds/bull_bellow.tres")
@export var ram_sound: ChipSound = preload("res://resources/sounds/slam.tres")
@export var crash_sound: ChipSound = preload("res://resources/sounds/smash.tres")

var phase: Phase = Phase.WALK
var _phase_left: float = 0.0
## The way it paws towards and then charges.
var _charge_way: Vector2 = Vector2.ZERO
var _rammed: CharacterBody3D
var _thrown_left: float = 0.0


func _wish(target: Node3D) -> Vector2:
	match phase:
		Phase.WALK:
			return super(target)
		Phase.CHARGE:
			return _charge_way
	return Vector2.ZERO


func _speed() -> float:
	return charge_speed if phase == Phase.CHARGE else speed


func _braking() -> float:
	return charge_braking if phase == Phase.CHARGE else braking


func _facing(_target: Node3D, wish: Vector2) -> Vector2:
	return _charge_way if phase in [Phase.PAW, Phase.CHARGE] else wish


func _advance_hit(delta: float, target: Node3D) -> void:
	_watch_thrown(delta)
	# Resting after a charge is a rest like any other: friends make it shorter (see Enemy.pace).
	_phase_left -= delta * (pace() if phase == Phase.REST else 1.0)
	match phase:
		Phase.WALK:
			if target != null and _wait <= 0.0 and _flat_to(target).length() <= charge_range and _can_see(target):
				_charge_way = _flat_to(target).normalized()
				_begin(Phase.PAW, paw_time)
				WorldLink.sound(growl_sound, self)
		Phase.PAW:
			if target != null:
				_charge_way = _flat_to(target).normalized()
			if _phase_left <= 0.0:
				_begin(Phase.CHARGE, charge_time)
				WorldLink.sound(bellow_sound, self)
		Phase.CHARGE:
			var victim: CharacterBody3D = _victim_in_way()
			if victim != null:
				_land(victim)
				velocity = Vector3(0.0, velocity.y, 0.0)
				_begin(Phase.REST, rest_time)
			elif _phase_left <= 0.0:
				_begin(Phase.REST, rest_time)
		Phase.REST:
			if _phase_left <= 0.0:
				phase = Phase.WALK
				_wait = interval


## A charge that runs into a wall stuns the bull. What breaks, like a tombstone, it smashes through.
func _after_move(_delta: float) -> void:
	if phase != Phase.CHARGE or not is_on_wall():
		return
	var walls: int = 0
	for i: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(i)
		var breakable: Breakable = collision.get_collider() as Breakable
		if breakable != null:
			breakable.shatter()
		elif absf(collision.get_normal().y) < 0.7:
			walls += 1
	if walls > 0:
		Statuses.find_in(self).apply(stun, null, 1.0, null, wall_stun / stun.duration)
		WorldLink.sound_at(crash_sound, get_parent(), global_position)
		_begin(Phase.REST, rest_time)


func _cancel() -> void:
	super()
	if phase != Phase.WALK:
		_wait = interval
	phase = Phase.WALK


func net_values() -> PackedFloat32Array:
	var values: PackedFloat32Array = super()
	values.append(phase)
	return values


func take_net_values(values: PackedFloat32Array) -> void:
	super(values)
	if values.size() > VALUES:
		phase = clampi(int(values[VALUES]), 0, Phase.REST) as Phase
	_charge_way = Vector2(-sin(facing_yaw), -cos(facing_yaw))


func follow(delta: float) -> void:
	_watch_thrown(delta)


func _begin(next: Phase, seconds: float) -> void:
	phase = next
	_phase_left = seconds


## The first of its prey in reach that is not down.
func _victim_in_way() -> CharacterBody3D:
	for body: Node3D in _prey():
		if not Stats.find_in(body).is_dead() and _flat_to(body).length() <= reach and absf(body.global_position.y - global_position.y) < 1.5:
			return body as CharacterBody3D
	return null


## Its charge runs into someone.
func _strike(target: Node3D) -> void:
	var victim: CharacterBody3D = target as CharacterBody3D
	Stats.find_in(victim).take_hit(Hit.make(charge_damage, DamageType.Kind.PHYSICAL, HitQuery.center_of(self), self))
	var away: Vector3 = Vector3(_charge_way.x, 0.0, _charge_way.y)
	Knockback.push(victim, away * charge_knockback + Vector3.UP * charge_knockback * charge_lift)
	WorldLink.sound(ram_sound, self)
	_rammed = victim
	_thrown_left = thrown_window


## A player it threw who hits a wall soon after is stunned.
func _watch_thrown(delta: float) -> void:
	if _rammed == null:
		return
	_thrown_left -= delta
	if not is_instance_valid(_rammed) or _thrown_left <= 0.0:
		_rammed = null
	elif _rammed.is_on_wall():
		Statuses.find_in(_rammed).apply(stun, self, 1.0, null, thrown_stun / stun.duration)
		_rammed = null

class_name Necromancer
extends Enemy
## The Novice Necromancer, the Haunted Graveyard's boss: a tall skeleton in a cloak with a staff. Close by
## it swings the staff; further off it shoots green fire that sets its target burning. Every so often it
## lets loose flaming skulls that home in and burst, calls a green fireball down from the sky onto its
## target (a red circle marks the spot a second before it lands), and while none of its own stand it
## raises skeletons to fight beside it. They drop nothing, do not come back, and crumble when it falls.
## With friends near it marks every one of them, and raises a skeleton more for each.

enum Action { NONE, BOLT, SKULLS, SUMMON, FIREBALL }

@export_group("Spells")
## Keeps this far from its target as it walks; casts at targets within the range.
@export var keep_distance: float = 5.0
@export var cast_range: float = 16.0
@export var bolt: ProjectileData = preload("res://resources/projectiles/necro_bolt.tres")
@export var bolt_damage: float = 14.0
@export var bolt_windup: float = 0.5
@export var bolt_interval: float = 2.6
@export var burning: StatusData = preload("res://resources/statuses/burning.tres")
@export var skull: ProjectileData = preload("res://resources/projectiles/flaming_skull.tres")
@export var skull_damage: float = 12.0
@export var skull_count: int = 3
@export var skull_windup: float = 0.8
@export var skull_interval: float = 9.0
## The fireball from the sky: its cast, then the mark, then the burst (see [SkyFireball]).
@export var fireball_windup: float = 0.7
@export var fireball_delay: float = Telegraph.TIME
@export var fireball_damage: float = 45.0
@export var fireball_radius: float = 2.6
@export var fireball_knockback: float = 13.0
@export var fireball_interval: float = 12.0
## With friends the fireball marks every player this near at once, and each raises a skeleton more.
@export var party_reach: float = 30.0
@export var minion: PackedScene = preload("res://scenes/enemies/skeleton.tscn")
## Skeletons it raises alone; one more for every further player near.
@export var minion_count: int = 3
@export var summon_windup: float = 1.2
@export var summon_interval: float = 22.0
## Seconds a raised skeleton lies as bones before it is gone.
@export var minion_remains: float = 6.0
## Only looks: the burst where it raises the dead.
@export var raise_colors: PackedColorArray = PackedColorArray([Color(0.9, 1, 0.9), Color(0.35, 1, 0.45), Color(0.1, 0.25, 0.12)])

var action: Action = Action.NONE
var _action_left: float = 0.0
var _action_time: float = 1.0
## Seconds until each spell may be cast again; the first ones come soon.
var _cooldowns: Dictionary[Action, float] = {Action.BOLT: 1.5, Action.SKULLS: 5.0, Action.SUMMON: 10.0, Action.FIREBALL: 7.0}
var _minions: Array[Enemy] = []


func windup_share() -> float:
	if action != Action.NONE:
		return 1.0 - _action_left / maxf(_action_time, 0.01)
	return super()


func action_name() -> StringName:
	match action:
		Action.BOLT:
			return &"bolt"
		Action.SKULLS:
			return &"skulls"
		Action.SUMMON:
			return &"summon"
		Action.FIREBALL:
			return &"fireball"
	return &""


## The skeletons it raised that still stand.
func minions() -> Array[Enemy]:
	# Untyped: a skeleton gone for good is a freed object, which a typed argument refuses.
	_minions = _minions.filter(func(raised: Variant) -> bool: return is_instance_valid(raised) and not (raised as Enemy).is_down())
	return _minions


func _wish(target: Node3D) -> Vector2:
	if action != Action.NONE or target == null:
		return Vector2.ZERO if action != Action.NONE else super(target)
	var way: Vector2 = _flat_to(target)
	return _way_to(target.global_position) if (way.length() > keep_distance or not _can_see(target)) and _hit_in < 0.0 else Vector2.ZERO


func _facing(target: Node3D, wish: Vector2) -> Vector2:
	return _flat_to(target).normalized() if target != null else wish


func _advance_hit(delta: float, target: Node3D) -> void:
	for kind: Action in _cooldowns:
		_cooldowns[kind] = maxf(_cooldowns[kind] - delta * pace(), 0.0)
	if action != Action.NONE:
		_action_left -= delta
		if _action_left <= 0.0:
			_perform(action, target)
			action = Action.NONE
			since_strike = 0.0
		return
	# The staff for whoever comes close.
	if _hit_in >= 0.0 or (target != null and global_position.distance_to(target.global_position) <= reach):
		super(delta, target)
		return
	if target == null:
		return
	var distance: float = _flat_to(target).length()
	if _cooldowns[Action.SUMMON] <= 0.0 and minions().is_empty():
		_begin(Action.SUMMON, summon_windup, summon_interval)
	elif distance <= cast_range and _cooldowns[Action.FIREBALL] <= 0.0:
		_begin(Action.FIREBALL, fireball_windup, fireball_interval)
	elif distance <= cast_range and _cooldowns[Action.SKULLS] <= 0.0:
		_begin(Action.SKULLS, skull_windup, skull_interval)
	elif distance <= cast_range and _cooldowns[Action.BOLT] <= 0.0 and _can_see(target):
		_begin(Action.BOLT, bolt_windup, bolt_interval)


func _cancel() -> void:
	super()
	action = Action.NONE


func _on_died() -> void:
	super()
	for raised: Enemy in minions():
		Stats.find_in(raised).take_damage(100000.0)


func _begin(kind: Action, seconds: float, cooldown: float) -> void:
	action = kind
	_action_left = seconds
	_action_time = seconds
	_cooldowns[kind] = cooldown + seconds


func _perform(kind: Action, target: Node3D) -> void:
	match kind:
		Action.BOLT:
			if target != null:
				var from: Vector3 = _hand_point(0.0)
				var hit: Hit = Hit.make(bolt_damage, DamageType.Kind.FIRE, from, self)
				hit.status = burning
				Projectile.launch(get_parent(), bolt, from, from, (HitQuery.center_of(target) - from).normalized(), self, hit)
		Action.SKULLS:
			for i: int in skull_count:
				var side: float = float(i) - float(skull_count - 1) * 0.5
				var from: Vector3 = _hand_point(side * 0.6) + Vector3.UP * 0.6
				var ahead: Vector3 = _forward().rotated(Vector3.UP, side * 0.5) + Vector3.UP * 0.5
				Projectile.launch(get_parent(), skull, from, from, ahead.normalized(), self, Hit.make(skull_damage, DamageType.Kind.FIRE, from, self))
		Action.FIREBALL:
			if target != null:
				for at: Vector3 in _fireball_spots(target):
					WorldLink.tell(self, &"fireball", [at])
					_call_fireball(at)
		Action.SUMMON:
			var count: int = minion_count + maxi(players_near().size() - 1, 0)
			for i: int in count:
				var angle: float = TAU * i / count + facing_yaw
				_raise(global_position + Vector3(cos(angle), 0.0, sin(angle)) * 2.5)


## The players within [member party_reach] who are up and not invisible: its spells grow with them.
func players_near() -> Array[Player]:
	var near: Array[Player] = []
	for body: Node3D in _prey():
		if body is Player and is_fair(body) and global_position.distance_to(body.global_position) <= party_reach:
			near.append(body as Player)
	return near


## Where the fireball lands: on its target, and with friends on every other player near as well.
func _fireball_spots(target: Node3D) -> Array[Vector3]:
	var spots: Array[Vector3] = [target.global_position]
	var near: Array[Player] = players_near()
	if near.size() > 1:
		for player: Player in near:
			if player != target:
				spots.append(player.global_position)
	return spots


## On every machine, each for those it decides about.
func _call_fireball(at: Vector3) -> void:
	var fireball: SkyFireball = SkyFireball.new()
	fireball.delay = fireball_delay
	fireball.damage = fireball_damage
	fireball.radius = fireball_radius
	fireball.knockback = fireball_knockback
	SkyFireball.call_down(get_parent(), at, self, fireball)


func take_moment(kind: StringName, args: Array) -> void:
	if kind == &"fireball" and NetCheck.fits(args, [TYPE_VECTOR3]):
		_call_fireball(args[0])
	else:
		super(kind, args)


func net_values() -> PackedFloat32Array:
	var values: PackedFloat32Array = super()
	values.append_array([float(action), _action_left, _action_time])
	return values


func take_net_values(values: PackedFloat32Array) -> void:
	super(values)
	if values.size() >= VALUES + 3:
		action = clampi(int(values[VALUES]), 0, Action.FIREBALL) as Action
		_action_left = values[VALUES + 1]
		_action_time = values[VALUES + 2]


## Raises one skeleton of its own, which leaves nothing behind.
func _raise(at: Vector3) -> void:
	var raised: Enemy = minion.instantiate() as Enemy
	raised.respawns = false
	raised.recover_time = minion_remains
	raised.strip()
	get_parent().add_child(raised)
	raised.global_position = at + Vector3.UP * 0.1
	raised.reset_physics_interpolation()
	raised.rise()
	_minions.append(raised)
	WorldLink.explode(get_parent(), at + Vector3.UP * 0.8, 1.2, raise_colors)


func _forward() -> Vector3:
	return Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))


## Where its spells leave: in front of it at staff height, [param side] metres to its right.
func _hand_point(side: float) -> Vector3:
	var right: Vector3 = _forward().cross(Vector3.UP)
	return global_position + Vector3.UP * 1.9 + _forward() * 0.7 + right * side

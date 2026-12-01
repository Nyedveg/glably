class_name Necromancer
extends Enemy
## The Novice Necromancer, the Haunted Graveyard's boss: a tall skeleton in a cloak with a staff. Close by
## it swings the staff; further off it shoots green fire that sets its target burning. Every so often it
## lets loose flaming skulls that home in and burst, and while none of its own stand it raises skeletons
## to fight beside it. They drop nothing, do not come back, and crumble when it falls.

enum Action { NONE, BOLT, SKULLS, SUMMON }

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
@export var minion: PackedScene = preload("res://scenes/enemies/skeleton.tscn")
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
var _cooldowns: Dictionary[Action, float] = {Action.BOLT: 1.5, Action.SKULLS: 5.0, Action.SUMMON: 10.0}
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
	return &""


## The skeletons it raised that still stand.
func minions() -> Array[Enemy]:
	_minions = _minions.filter(func(raised: Enemy) -> bool: return is_instance_valid(raised) and not raised.is_down())
	return _minions


func _wish(target: Player) -> Vector2:
	if action != Action.NONE or target == null:
		return Vector2.ZERO if action != Action.NONE else super(target)
	var way: Vector2 = _flat_to(target)
	return way.normalized() if way.length() > keep_distance and _hit_in < 0.0 else Vector2.ZERO


func _facing(target: Player, wish: Vector2) -> Vector2:
	return _flat_to(target).normalized() if target != null else wish


func _advance_hit(delta: float, target: Player) -> void:
	for kind: Action in _cooldowns:
		_cooldowns[kind] = maxf(_cooldowns[kind] - delta, 0.0)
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


func _perform(kind: Action, target: Player) -> void:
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
		Action.SUMMON:
			for i: int in minion_count:
				var angle: float = TAU * i / minion_count + _pivot.rotation.y
				_raise(global_position + Vector3(cos(angle), 0.0, sin(angle)) * 2.5)


## Raises one skeleton of its own, which leaves nothing behind.
func _raise(at: Vector3) -> void:
	var raised: Enemy = minion.instantiate() as Enemy
	raised.respawns = false
	raised.recover_time = minion_remains
	for unwanted: String in ["LootDropper", "SpoonDropper", "XpReward"]:
		var node: Node = raised.get_node_or_null(unwanted)
		if node != null:
			raised.remove_child(node)
			node.free()
	get_parent().add_child(raised)
	raised.global_position = at + Vector3.UP * 0.1
	raised.reset_physics_interpolation()
	raised.rise()
	_minions.append(raised)
	Explosion.spawn(get_parent(), at + Vector3.UP * 0.8, 1.2, raise_colors)


func _forward() -> Vector3:
	return Vector3(-sin(_pivot.rotation.y), 0.0, -cos(_pivot.rotation.y))


## Where its spells leave: in front of it at staff height, [param side] metres to its right.
func _hand_point(side: float) -> Vector3:
	var right: Vector3 = _forward().cross(Vector3.UP)
	return global_position + Vector3.UP * 1.9 + _forward() * 0.7 + right * side

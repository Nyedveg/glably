class_name Enemy
extends CharacterBody3D
## A monster: walks to whoever taunted it, else the nearest player it sees who is not down, else whoever
## just hurt it, and hits them. It keeps after a target it lost sight of for [member chase_time], then
## goes back to its place. It can be thrown and slowed, and stands still while stunned. Knocked out it
## lies as bones, passed through by everything, and some time later comes back at its place, unless it
## does not [member respawns].
##
## The plain skeleton is this as it is. Others change how they move and attack through the hooks
## [method _wish], [method _speed], [method _braking], [method _facing], [method _advance_hit],
## [method _after_move], [method _cancel] and [method _lean].

## What its kills are counted as, see [Records].
@export var record_name: String = ""
## How strong it is, for a dungeon's rolls: heavier ones are rarer, and more common with more players
## (see [DungeonScaling]).
@export var weight: int = 1
## Stands at its post, like a caster on a roof: turns and attacks, but never walks.
@export var posted: bool = false
@export var speed: float = 3.2
@export var sight: float = 12.0
## Metres from the middle of its body.
@export var reach: float = 1.5
@export var damage: float = 8.0
## Seconds between two hits, and before a hit lands.
@export var interval: float = 1.3
@export var windup: float = 0.35
@export var gravity: float = 32.0
## Seconds from being knocked out until it is back at its place.
@export var recover_time: float = 6.0
## Slows down this much after being thrown, and speeds up or slows down this much walking, in m/s per
## second.
@export var braking: float = 22.0
## Speed its hits throw the target away with. 0 for none.
@export var knockback: float = 0.0
## Share of every push it takes. Only bosses and mini-bosses shrug some off; players never do.
@export_range(0.0, 1.0, 0.05) var knockback_taken: float = 1.0
## Seconds it keeps after a target it can no longer see, and how far it follows one at all.
@export var chase_time: float = 8.0
@export var leash: float = 30.0
## A hit that has begun still lands on a target this many times its reach away.
@export var strike_reach: float = 1.5
## Comes back after being knocked out. Summoned ones and bosses are gone instead.
@export var respawns: bool = true
## Lies under the ground, unseen and untouchable, until [method rise] (see [Awakening]).
@export var dormant: bool = false
## Seconds it takes to climb out of the ground, when woken and when it comes back; it cannot be hit
## or act until it is out.
@export var rise_time: float = 1.5
## Only looks: how deep it starts, and the dirt it throws up.
@export var rise_depth: float = 1.9
## Climbing out, it breaks the nearest whole tombstone this near, whose stray skull flies at once.
@export var tombstone_reach: float = 2.5
@export var dirt_colors: PackedColorArray = PackedColorArray([Color(0.55, 0.45, 0.32), Color(0.36, 0.28, 0.2), Color(0.18, 0.15, 0.12)])

## Seconds since its last attack struck, for looks.
var since_strike: float = INF

var _post: Vector3 = Vector3.ZERO
var _wait: float = 0.0
## Seconds until a hit that has begun lands. Negative for none.
var _hit_in: float = -1.0
var _recover_left: float = 0.0
var _thrown: bool = false
## Whom it chases, and for how long it has not seen them.
var _chased: Player
var _unseen_for: float = 0.0
var _layer: int = 0
## Seconds until it begins to rise (negative for not), and until it is out.
var _rise_wait: float = -1.0
var _rise_left: float = 0.0
var _pivot_height: float = 0.0

@onready var _stats: Stats = $Stats
@onready var _pivot: Node3D = $Pivot


func _ready() -> void:
	add_to_group(MapView.TARGET_GROUP)
	_post = global_position
	_layer = collision_layer
	_pivot_height = _pivot.position.y
	_stats.died.connect(_on_died)
	if dormant:
		collision_layer = 0
		visible = false


func _physics_process(delta: float) -> void:
	if _recover_left > 0.0:
		_recover(delta)
		return
	if _rise_wait > 0.0:
		_rise_wait -= delta
		if _rise_wait <= 0.0:
			_begin_rise()
		return
	if dormant:
		return
	if _rise_left > 0.0:
		_rise_left -= delta
		if _rise_left <= 0.0:
			collision_layer = _layer
		return
	_wait = maxf(_wait - delta, 0.0)
	since_strike += delta
	var is_stunned: bool = _is_stunned()
	if is_stunned:
		# Stands still and drops what it began, but can still be thrown.
		_cancel()
	var target: Player = null if is_stunned else _choose_target(delta)
	_advance_hit(delta, target)
	var wish: Vector2 = Vector2.ZERO if is_stunned or posted else _wish(target)
	var flat: Vector2 = Vector2(velocity.x, velocity.z)
	if _thrown:
		flat = flat.move_toward(Vector2.ZERO, braking * delta * (1.0 if is_on_floor() else 0.2))
		_thrown = not is_on_floor() or flat.length() > _speed()
	else:
		flat = flat.move_toward(wish * _speed() * _stats.total_move_speed(), _braking() * delta)
	velocity = Vector3(flat.x, velocity.y - gravity * delta, flat.y)
	var facing: Vector2 = Vector2.ZERO if is_stunned else _facing(target, wish)
	if facing != Vector2.ZERO:
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, atan2(-facing.x, -facing.y), minf(10.0 * delta, 1.0))
	move_and_slide()
	_after_move(delta)


func _process(delta: float) -> void:
	visible = not dormant
	var lean: float = 0.0 if _stats.is_dead() else _lean()
	_pivot.rotation.x = lerpf(_pivot.rotation.x, lean, 1.0 - exp(-12.0 * delta))
	# Climbing out: up from under the ground, wobbling, faster at first.
	var out: float = rise_share()
	_pivot.position.y = _pivot_height - rise_depth * pow(1.0 - out, 2.0)
	_pivot.rotation.z = sin(out * 30.0) * 0.12 * (1.0 - out)


## Grows for a party: [param health_factor] times the health, and every hit it deals
## [param damage_bonus] stronger, through its [Stats] (see [DungeonScaling]). Full health after.
func strengthen(health_factor: float, damage_bonus: float) -> void:
	_stats.max_health *= health_factor
	var bonuses: StatBonuses = StatBonuses.new()
	bonuses.damage_dealt = damage_bonus
	_stats.set_bonuses(bonuses)
	_stats.reset()


## Climbs out of the ground after [param delay] seconds: a dormant one wakes, any other comes up again.
func rise(delay: float = 0.0) -> void:
	# A dungeon's sleeper does not process until now.
	process_mode = Node.PROCESS_MODE_INHERIT
	_rise_wait = delay
	if delay <= 0.0:
		_begin_rise()


## How far it is out of the ground, from 0 to 1 (1 while standing). For looks.
func rise_share() -> float:
	if dormant or _rise_wait > 0.0:
		return 0.0
	return 1.0 - _rise_left / maxf(rise_time, 0.01) if _rise_left > 0.0 else 1.0


## Returns true while it lies under the ground or climbs out.
func is_rising() -> bool:
	return dormant or _rise_wait > 0.0 or _rise_left > 0.0


## Thrown by an explosion or a push.
func throw(push: Vector3) -> void:
	velocity += push * knockback_taken
	_thrown = true
	_cancel()


## Returns how far a hit that has begun is, from 0 to 1, or -1 while none is. For looks.
func windup_share() -> float:
	return 1.0 - _hit_in / maxf(windup, 0.01) if _hit_in >= 0.0 else -1.0


## What the attack that winds up is, for looks: empty for the plain one.
func action_name() -> StringName:
	return &""


## Returns true while knocked out.
func is_down() -> bool:
	return _stats.is_dead()


## Who it goes for now: what [method _find_target] finds, else whom it chased until it has not seen
## them for [member chase_time].
func _choose_target(delta: float) -> Player:
	var found: Player = _find_target()
	if found != null:
		_chased = found
		_unseen_for = 0.0
		return found
	if _chased != null and _can_chase(_chased):
		_unseen_for += delta
		if _unseen_for <= chase_time:
			return _chased
	_chased = null
	return null


## Returns true for a player it may still go after: there, up, visible and within the leash.
func _can_chase(player: Player) -> bool:
	return (is_instance_valid(player) and not player.stats.is_dead() and not player.statuses.is_invisible()
		and global_position.distance_to(player.global_position) <= leash)


## Whoever taunted it, else the nearest player it can see, else whoever hurt it while it is still in
## combat. Invisible ones are lost.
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
	var attacker: Player = _stats.get_last_attacker() as Player
	if best == null and attacker != null and _stats.is_in_combat() and _can_chase(attacker):
		return attacker
	return best


func _can_see(player: Player) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(HitQuery.center_of(self), HitQuery.center_of(player), HitQuery.WORLD_MASK, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _is_stunned() -> bool:
	var statuses: Statuses = Statuses.find_in(self)
	return statuses != null and statuses.is_stunned()


## The way from here to [param body] on the ground.
func _flat_to(body: Node3D) -> Vector2:
	return Vector2(body.global_position.x - global_position.x, body.global_position.z - global_position.z)


## Hook: the direction to walk in, length 0 to 1. To the target, or back to its place.
func _wish(target: Player) -> Vector2:
	var goal: Vector3 = target.global_position if target != null else _post
	var way: Vector2 = Vector2(goal.x - global_position.x, goal.z - global_position.z)
	var near: float = reach * 0.75 if target != null else 0.4
	return way.normalized() if way.length() > near and _hit_in < 0.0 else Vector2.ZERO


## Hook: top speed, before slowness.
func _speed() -> float:
	return speed


## Hook: how fast it gets up to speed or stops, in m/s per second.
func _braking() -> float:
	return braking


## Hook: the way it turns to, or zero to keep its facing.
func _facing(_target: Player, wish: Vector2) -> Vector2:
	return wish


## Hook: begins and lands its attacks. A hit begins in reach and lands after its windup, if the target is
## still there.
func _advance_hit(delta: float, target: Player) -> void:
	if _hit_in >= 0.0:
		_hit_in -= delta
		if _hit_in < 0.0:
			since_strike = 0.0
		if _hit_in < 0.0 and target != null and global_position.distance_to(target.global_position) <= reach * strike_reach:
			target.stats.take_hit(Hit.make(damage, DamageType.Kind.PHYSICAL, HitQuery.center_of(self), self))
			if knockback > 0.0:
				var away: Vector3 = (target.global_position - global_position) * Vector3(1.0, 0.0, 1.0)
				Knockback.push(target, away.normalized() * knockback + Vector3.UP * knockback * 0.45)
	elif target != null and _wait <= 0.0 and global_position.distance_to(target.global_position) <= reach:
		_wait = interval
		_hit_in = windup


## Hook: after the body moved this tick.
func _after_move(_delta: float) -> void:
	pass


## Hook: drops what it began, when stunned, thrown or knocked out.
func _cancel() -> void:
	_hit_in = -1.0


## Hook: how far the body leans forward (negative: back), in radians. Only looks.
func _lean() -> float:
	return 0.0


func _on_died() -> void:
	_recover_left = recover_time
	_chased = null
	# Bones are passed through.
	collision_layer = 0
	_cancel()


func _recover(delta: float) -> void:
	_recover_left -= delta
	velocity = Vector3(0.0, velocity.y - gravity * delta, 0.0)
	move_and_slide()
	if _recover_left <= 0.0 and not respawns:
		queue_free()
	elif _recover_left <= 0.0:
		global_position = _post
		velocity = Vector3.ZERO
		reset_physics_interpolation()
		_stats.reset()
		_begin_rise()


func _begin_rise() -> void:
	dormant = false
	_rise_wait = -1.0
	_rise_left = rise_time
	collision_layer = 0
	velocity = Vector3.ZERO
	Explosion.spawn(get_parent(), global_position + Vector3.UP * 0.2, 0.9, dirt_colors)
	_break_tombstone()


## Shatters the nearest whole [Breakable] with a stray shot within [member tombstone_reach].
func _break_tombstone() -> void:
	var from: Vector3 = global_position + Vector3.UP * 0.6
	var nearest: Breakable = null
	for body: Node3D in HitQuery.find(get_world_3d(), from, tombstone_reach, from, [get_rid()]):
		var stone: Breakable = body as Breakable
		if stone != null and stone.stray != null and not stone.is_broken():
			if nearest == null or from.distance_to(stone.global_position) < from.distance_to(nearest.global_position):
				nearest = stone
	if nearest != null:
		nearest.shatter()

class_name Enemy
extends CharacterBody3D
## A monster: walks to whoever taunted it, else the nearest prey it sees who is not down (players and their
## familiars, the group [constant PREY]), else whoever just hurt it, and hits them. It keeps after a target it lost sight of for [member chase_time], then
## goes back to its place. It can be thrown and slowed, and stands still while stunned. Knocked out it
## lies as bones, passed through by everything, and some time later comes back at its place, unless it
## does not [member respawns].
##
## The plain skeleton is this as it is. Others change how they move and attack through the hooks
## [method _wish], [method _speed], [method _braking], [method _facing], [method _advance_hit],
## [method _after_move], [method _cancel] and [method _lean].
##
## With friends the host's are the ones that live; the others show them ([WorldLink]): what is done in the tick
## does not run there, [method take_net_state] and [method take_moment] do. One with more to show than the plain
## one adds it to [method net_values]; whatever has to happen on every machine is told with
## [method WorldLink.tell]; and its attacks land with [method _land].

## Everyone enemies go for: players and what fights beside them.
const PREY: StringName = &"prey"
## How many numbers [method net_values] has here; others add theirs after them.
const VALUES: int = 8

## What its kills are counted as, see [Records].
@export var record_name: String = ""
## How strong it is, for a dungeon's rolls: heavier ones are rarer, and more common with more players
## (see [DungeonScaling]).
@export var weight: int = 1
## How many of them always come together, like parrots.
@export_range(1, 12) var bunch: int = 1
## Floats instead of falling, for as long as it stands; see [UndeadParrot].
@export var flies: bool = false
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
## Optional: what its plain hits may give, and how likely (a pirate's cutlass bleeds).
@export var status: StatusData
@export_range(0.0, 1.0, 0.05) var status_chance: float = 1.0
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
@export_group("Stagger")
## A melee hit that takes at least this share of its health interrupts it: whatever it does is cut and it
## flinches, again with every such hit. 0: never, like bosses, mini-bosses and the big ones.
@export_range(0.0, 1.0, 0.01) var poise: float = 0.04
## Seconds a hit of just that share holds it, how much longer a hit of all its health would, and the most.
@export var stagger_time: float = 0.35
@export var stagger_per_share: float = 4.0
@export var stagger_most: float = 1.2
@export_group("Finding its way")
## How high it jumps over what stands in its way; 0 for none.
@export var jump_height: float = 1.5
## Seconds between two looks at the way to its goal (see [RoomPaths]).
@export var path_interval: float = 0.4
@export_group("Dash")
## Closes the gap to a target it sees between these distances; a speed of 0 for none.
@export var dash_speed: float = 0.0
@export var dash_from: float = 2.6
@export var dash_to: float = 6.5
## It crouches this long first, then dashes this long at most.
@export var dash_windup: float = 0.3
@export var dash_time: float = 0.35
@export var dash_interval: float = 4.5
@export_group("")

## Its number on every machine of a game with friends, 0 without.
var told_id: int = 0

## The room it belongs to, if any: once that is awake it always knows where the players in it are.
var room: DungeonRoom
## Seconds left of a stagger, and how long it was.
var _stagger_left: float = 0.0
var _stagger_whole: float = 1.0
## The way it goes now and the point of it it is walking to.
var _path: PackedVector3Array = []
var _path_at: int = 0
var _path_wait: float = 0.0
var _walks_straight: bool = true
## How long it has been pushing against something.
var _blocked_for: float = 0.0
var _dash_wait: float = 1.5
var _dash_crouch: float = 0.0
var _dash_left: float = 0.0
var _dash_way: Vector2 = Vector2.ZERO
## Seconds since its last attack struck, for looks.
var since_strike: float = INF
## Where it faces (radians about Y), turned in the tick; its model shows it on pose frames ([PoseClock]).
var facing_yaw: float = 0.0
var _pose_time: float = 0.0

var _post: Vector3 = Vector3.ZERO
var _wait: float = 0.0
## Seconds until a hit that has begun lands. Negative for none.
var _hit_in: float = -1.0
var _recover_left: float = 0.0
var _thrown: bool = false
## Whom it chases, and for how long it has not seen them.
var _chased: Node3D
var _unseen_for: float = 0.0
var _layer: int = 0
## Seconds until it begins to rise (negative for not), and until it is out.
var _rise_wait: float = -1.0
var _rise_left: float = 0.0
## Seconds left of its entrance, how many of them it stands at the end, and where it goes, see [method enter].
var _enter_left: float = 0.0
var _enter_stand: float = 0.0
var _enter_to: Vector3 = Vector3.ZERO
var _pivot_height: float = 0.0

## Rolls the same way on every machine: seeded by where it stands when it appears.
var _random: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _stats: Stats = $Stats
@onready var _pivot: Node3D = $Pivot


func _ready() -> void:
	add_to_group(MapView.TARGET_GROUP)
	_post = global_position
	_random.seed = hash([record_name, _post.snapped(Vector3.ONE * 0.1)])
	_layer = collision_layer
	_pivot_height = _pivot.position.y
	facing_yaw = _pivot.rotation.y
	_stats.died.connect(_on_died)
	_stats.melee_taken.connect(_on_melee_taken)
	var above: Node = get_parent()
	while above != null and room == null:
		room = above as DungeonRoom
		above = above.get_parent()
	# Not all of them look for their way in the same tick.
	_path_wait = (get_index() % 8) * path_interval / 8.0
	if dormant:
		collision_layer = 0
		visible = false
	# Shown from the host.
	set_physics_process(not _stats.mirrored)
	if WorldLink.current() != null:
		WorldLink.current().meet(self)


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
	if _enter_left > 0.0:
		_advance_entrance(delta)
		return
	_wait = maxf(_wait - delta * pace(), 0.0)
	since_strike += delta
	_stagger_left = maxf(_stagger_left - delta, 0.0)
	_path_wait -= delta
	var is_stunned: bool = _is_stunned() or is_staggered()
	if is_stunned:
		# Stands still and drops what it began, but can still be thrown.
		_cancel()
	var target: Node3D = null if is_stunned else _choose_target(delta)
	_advance_hit(delta, target)
	_advance_dash(delta, target)
	var wish: Vector2 = Vector2.ZERO if is_stunned or posted else _wish(target)
	var flat: Vector2 = Vector2(velocity.x, velocity.z)
	if _thrown:
		flat = flat.move_toward(Vector2.ZERO, braking * delta * (1.0 if is_on_floor() or flies else 0.2))
		_thrown = (not is_on_floor() and not flies) or flat.length() > _speed()
		if flies:
			velocity.y = move_toward(velocity.y, 0.0, braking * delta)
	elif _dash_crouch > 0.0 or _dash_left > 0.0:
		flat = _dash_way * dash_speed if _dash_left > 0.0 else Vector2.ZERO
		wish = _dash_way
	else:
		flat = flat.move_toward(wish * _speed() * _stats.total_move_speed(), _braking() * delta)
	velocity = Vector3(flat.x, velocity.y - (0.0 if flies else gravity * delta), flat.y)
	var facing: Vector2 = Vector2.ZERO if is_stunned else _facing(target, wish)
	if facing != Vector2.ZERO:
		facing_yaw = lerp_angle(facing_yaw, atan2(-facing.x, -facing.y), minf(10.0 * delta, 1.0))
	move_and_slide()
	_after_move(delta)
	_jump_if_blocked(delta, wish)


func _process(delta: float) -> void:
	visible = not dormant
	_pose_time += delta
	if not PoseClock.advance(delta):
		return
	var step: float = _pose_time
	_pose_time = 0.0
	_pivot.rotation.y = facing_yaw
	var lean: float = 0.0 if _stats.is_dead() else _lean()
	_pivot.rotation.x = lerpf(_pivot.rotation.x, lean, 1.0 - exp(-12.0 * step))
	# Climbing out: up from under the ground, wobbling, faster at first.
	var out: float = rise_share()
	_pivot.position.y = _pivot_height - rise_depth * pow(1.0 - out, 2.0)
	_pivot.rotation.z = sin(out * 30.0) * 0.12 * (1.0 - out)


## Grows for a party: [param health_factor] times the health, every hit it deals [param damage_bonus]
## stronger, and its rests between attacks [param pace_bonus] shorter, through its [Stats] (see
## [DungeonScaling]). Full health after.
func strengthen(health_factor: float, damage_bonus: float, pace_bonus: float = 0.0) -> void:
	_stats.max_health *= health_factor
	var bonuses: StatBonuses = StatBonuses.new()
	bonuses.damage_dealt = damage_bonus
	bonuses.attack_speed = pace_bonus
	_stats.innate = bonuses
	_stats.set_bonuses(bonuses)
	_stats.reset()


## How fast its rests between attacks run out: 1 alone, faster with friends (see [method strengthen]).
## Windups, warnings and aim lines never change with it.
func pace() -> float:
	return _stats.total_attack_speed()


## Where the [param index]-th of a bunch stands, from the first.
static func beside(index: int, count: int) -> Vector3:
	var angle: float = TAU * index / maxf(count - 1, 1.0)
	return Vector3(cos(angle), 0.0, sin(angle)) * 1.4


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


## Returns true while it lies under the ground, climbs out or makes its entrance.
func is_rising() -> bool:
	return dormant or _rise_wait > 0.0 or _rise_left > 0.0 or is_entering()


## Walks to [param to] (on the ground) in [param seconds] and stands there for [param stand] more: a boss's
## entrance. Until then nothing can hit, throw or hold it, and it does not fight.
func enter(to: Vector3, seconds: float, stand: float) -> void:
	_enter_to = to
	_enter_left = seconds + stand
	_enter_stand = stand
	collision_layer = 0


## Returns true while it makes its entrance.
func is_entering() -> bool:
	return _enter_left > 0.0 and not is_down()


## Seconds left of its entrance.
func entrance_left() -> float:
	return maxf(_enter_left, 0.0)


func _advance_entrance(delta: float) -> void:
	_enter_left -= delta
	var way: Vector2 = Vector2(_enter_to.x - global_position.x, _enter_to.z - global_position.z)
	var walking: float = _enter_left - _enter_stand
	var flat: Vector2 = way / maxf(walking, delta) if walking > 0.0 else Vector2.ZERO
	velocity = Vector3(flat.x, velocity.y - gravity * delta, flat.y)
	if walking > 0.0 and way.length() > 0.05:
		facing_yaw = lerp_angle(facing_yaw, atan2(-way.x, -way.y), minf(10.0 * delta, 1.0))
	move_and_slide()
	if _enter_left <= 0.0:
		collision_layer = _layer
		_post = global_position


## What another machine needs to make it as it is, besides its scene, its place and [method net_values].
func net_birth() -> Dictionary:
	return {
		"dormant": dormant, "posted": posted, "respawns": respawns, "recover": recover_time, "health": _stats.max_health,
		"damage": _stats.innate.damage_dealt if _stats.innate != null else 0.0, "bare": get_node_or_null("LootDropper") == null,
	}


## Takes that on, before it enters the tree.
func take_net_birth(data: Dictionary) -> void:
	dormant = data.get("dormant") == true
	posted = data.get("posted") == true
	respawns = data.get("respawns") == true
	recover_time = clampf(_float_of(data, "recover", recover_time), 0.0, 600.0)
	var stats: Stats = Stats.find_in(self)
	stats.max_health = clampf(_float_of(data, "health", stats.max_health), 1.0, 1.0e7)
	stats.innate = StatBonuses.new()
	stats.innate.damage_dealt = clampf(_float_of(data, "damage", 0.0), -1.0, 100.0)
	stats.set_bonuses(stats.innate)
	if data.get("bare") == true:
		strip()


static func _float_of(data: Dictionary, key: String, otherwise: float) -> float:
	return data[key] if data.get(key) is float and is_finite(data[key] as float) else otherwise


## Leaves nothing behind and is worth nothing, like one that was raised.
func strip() -> void:
	for unwanted: String in ["LootDropper", "SpoonDropper", "XpReward"]:
		var node: Node = get_node_or_null(unwanted)
		if node != null:
			remove_child(node)
			node.free()


## What its looks need to know besides place, speed, facing and health, as numbers of half precision.
func net_values() -> PackedFloat32Array:
	return PackedFloat32Array([_hit_in, since_strike, _stagger_left, _stagger_whole, _dash_crouch, _dash_left, _rise_left, _enter_left])


## Takes them on. There may be fewer than there should be.
func take_net_values(values: PackedFloat32Array) -> void:
	if values.size() < VALUES:
		return
	_hit_in = values[0]
	since_strike = values[1]
	_stagger_left = values[2]
	_stagger_whole = values[3]
	_dash_crouch = values[4]
	_dash_left = values[5]
	_rise_left = values[6]
	_enter_left = values[7]


## The host says how it is at the moment shown.
func take_net_state(place: Vector3, new_velocity: Vector3, yaw: float, health: float, values: PackedFloat32Array) -> void:
	if dormant:
		dormant = false
		process_mode = Node.PROCESS_MODE_INHERIT
	var is_far: bool = global_position.distance_to(place) > WorldLink.JUMP_DISTANCE
	global_position = place
	if is_far:
		reset_physics_interpolation()
	velocity = new_velocity
	facing_yaw = yaw
	_stats.show_values(health, _stats.armor, _stats.gloop, false)
	take_net_values(values)
	collision_layer = 0 if is_down() or is_rising() else _layer


## Hook: every tick on a machine that only shows it, after [method take_net_state].
func follow(_delta: float) -> void:
	pass


## Hook: the host told something of it with [method WorldLink.tell].
func take_moment(kind: StringName, args: Array) -> void:
	if kind != &"strike" or not NetCheck.fits(args, [TYPE_STRING]):
		return
	# Whoever stepped back in time is not hit.
	var target: Node3D = WorldLink.find(args[0]) as Node3D
	if target != null and NetSession.decides(target) and is_fair(target) and global_position.distance_to(target.global_position) <= reach * strike_reach:
		_strike(target)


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


## Returns true while a stagger holds it.
func is_staggered() -> bool:
	return _stagger_left > 0.0


## How much of a stagger is left, from 1 to 0. For looks.
func stagger_share() -> float:
	return _stagger_left / maxf(_stagger_whole, 0.01)


## Returns true while it crouches for a dash or dashes. For looks.
func is_dashing() -> bool:
	return _dash_crouch > 0.0 or _dash_left > 0.0


## Returns true while knocked out.
func is_down() -> bool:
	return _stats.is_dead()


## Who it goes for now: what [method _find_target] finds, else whom it chased until it has not seen
## them for [member chase_time].
func _choose_target(delta: float) -> Node3D:
	var found: Node3D = _find_target()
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


## Returns true for someone it may still go after: there, up, visible and within the leash.
func _can_chase(body: Node3D) -> bool:
	return is_fair(body) and global_position.distance_to(body.global_position) <= leash


## Returns true for someone who is there, up and not invisible.
static func is_fair(body: Node3D) -> bool:
	var stats: Stats = Stats.find_in(body) if is_instance_valid(body) else null
	if stats == null or stats.is_dead():
		return false
	var statuses: Statuses = Statuses.find_in(body)
	return statuses == null or not statuses.is_invisible()


## Hook: everyone it may go for.
func _prey() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for node: Node in get_tree().get_nodes_in_group(PREY):
		found.append(node as Node3D)
	return found


## Whoever taunted it, else the nearest prey it can see, else whoever hurt it while it is still in
## combat. Invisible ones are lost.
func _find_target() -> Node3D:
	var statuses: Statuses = Statuses.find_in(self)
	var taunter: Node3D = statuses.taunter() if statuses != null else null
	if taunter != null and is_fair(taunter):
		return taunter
	if _knows_players():
		return _nearest_in_room()
	var best: Node3D = null
	var best_distance: float = sight
	for body: Node3D in _prey():
		var distance: float = global_position.distance_to(body.global_position)
		if distance <= best_distance and is_fair(body) and _can_see(body):
			best = body
			best_distance = distance
	var attacker: Node3D = _stats.get_last_attacker()
	# A friend's bomb is no reason to turn on it.
	if best == null and attacker != null and _stats.is_in_combat() and _can_chase(attacker) and not _stats.is_ally(Stats.find_in(attacker).team):
		return attacker
	return best


## Returns true while its room's fight is on: then it needs no eyes to know where the players are.
func _knows_players() -> bool:
	return room != null and room.is_awake and not room.is_cleared


func _nearest_in_room() -> Node3D:
	var best: Node3D = null
	var best_distance: float = INF
	for body: Node3D in _prey():
		var distance: float = global_position.distance_to(body.global_position)
		if distance < best_distance and is_fair(body) and room.is_inside(body.global_position):
			best = body
			best_distance = distance
	return best


func _can_see(body: Node3D) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(HitQuery.center_of(self), HitQuery.center_of(body), HitQuery.WORLD_MASK, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _is_stunned() -> bool:
	var statuses: Statuses = Statuses.find_in(self)
	return statuses != null and statuses.is_stunned()


## The way from here to [param body] on the ground.
func _flat_to(body: Node3D) -> Vector2:
	return Vector2(body.global_position.x - global_position.x, body.global_position.z - global_position.z)


## Hook: the direction to walk in, length 0 to 1. To the target, or back to its place.
func _wish(target: Node3D) -> Vector2:
	if _hit_in >= 0.0:
		return Vector2.ZERO
	if target == null:
		return _way_to(_post) if _flat_distance(_post) > 0.4 else Vector2.ZERO
	# Near enough only with nothing in between: behind a wall it goes on round it.
	if _flat_to(target).length() <= reach * 0.75 and _can_see(target):
		return Vector2.ZERO
	return _way_to(target.global_position)


## The direction to walk in to get to [param goal]: straight over level ground, else along a path round,
## over or down what lies between.
func _way_to(goal: Vector3) -> Vector2:
	var straight: Vector2 = Vector2(goal.x - global_position.x, goal.z - global_position.z).normalized()
	if room == null or room.paths == null or not room.paths.is_ready():
		return straight
	if _path_wait <= 0.0:
		_path_wait = path_interval
		_walks_straight = room.paths.is_level(global_position, goal)
		_path = PackedVector3Array() if _walks_straight else room.paths.path(global_position, goal, jump_height > 0.0)
		# The first point is the cell it stands in.
		_path_at = 1
	if _walks_straight or _path.size() < 2:
		return straight
	# Reached is also as high: under a ledge it still has to jump up.
	while _path_at < _path.size() - 1 and _flat_distance(_path[_path_at]) < 0.4 and absf(_path[_path_at].y - global_position.y) < 0.4:
		_path_at += 1
	var next: Vector3 = _path[mini(_path_at, _path.size() - 1)]
	return Vector2(next.x - global_position.x, next.z - global_position.z).normalized()


func _flat_distance(to: Vector3) -> float:
	return Vector2(to.x - global_position.x, to.z - global_position.z).length()


## Pushing against something low enough, it jumps it.
func _jump_if_blocked(delta: float, wish: Vector2) -> void:
	if jump_height <= 0.0 or wish == Vector2.ZERO or _thrown or not is_on_floor() or not is_on_wall() or not _wall_ahead(wish):
		_blocked_for = 0.0
		return
	_blocked_for += delta
	if _blocked_for < 0.12:
		return
	_blocked_for = 0.0
	var from: Vector3 = global_position + Vector3.UP * (jump_height + 0.05)
	var ahead: Vector3 = Vector3(wish.x, 0.0, wish.y) * 1.1
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + ahead, HitQuery.WORLD_MASK, [get_rid()])
	if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		velocity.y = sqrt(2.0 * gravity * (jump_height + 0.15))


func _wall_ahead(wish: Vector2) -> bool:
	var normal: Vector3 = get_wall_normal()
	return Vector2(normal.x, normal.z).dot(wish) < -0.3


## Crouches, then shoots at a target it sees that is near but not in reach.
func _advance_dash(delta: float, target: Node3D) -> void:
	_dash_wait = maxf(_dash_wait - delta, 0.0)
	if _dash_crouch > 0.0:
		_dash_crouch -= delta
		if _dash_crouch <= 0.0:
			_dash_left = dash_time
	elif _dash_left > 0.0:
		_dash_left -= delta
		if target != null and _flat_to(target).length() <= reach * 0.8:
			_dash_left = 0.0
		if _dash_left <= 0.0:
			# It may strike at once.
			_wait = 0.0
	elif dash_speed > 0.0 and _dash_wait <= 0.0 and target != null and not posted and not _thrown and _hit_in < 0.0 and is_on_floor():
		var distance: float = _flat_to(target).length()
		if distance >= dash_from and distance <= dash_to and absf(target.global_position.y - global_position.y) < 1.0 and _can_see(target):
			if room == null or room.paths == null or room.paths.is_level(global_position, target.global_position):
				_dash_way = _flat_to(target).normalized()
				_dash_crouch = dash_windup
				_dash_wait = dash_interval


## Hook: top speed, before slowness.
func _speed() -> float:
	return speed


## Hook: how fast it gets up to speed or stops, in m/s per second.
func _braking() -> float:
	return braking


## Hook: the way it turns to, or zero to keep its facing.
func _facing(_target: Node3D, wish: Vector2) -> Vector2:
	return wish


## Hook: begins and lands its attacks. A hit begins in reach and lands after its windup, if the target is
## still there.
func _advance_hit(delta: float, target: Node3D) -> void:
	if _hit_in >= 0.0:
		_hit_in -= delta
		if _hit_in < 0.0:
			since_strike = 0.0
		if _hit_in < 0.0 and target != null and global_position.distance_to(target.global_position) <= reach * strike_reach:
			_land(target)
	elif target != null and _wait <= 0.0 and not is_dashing() and global_position.distance_to(target.global_position) <= reach and _can_see(target):
		_wait = interval
		_hit_in = windup


## Its attack lands on [param target]: here, or on the machine that decides about that one ([method take_moment]).
func _land(target: Node3D) -> void:
	if NetSession.decides(target):
		_strike(target)
	else:
		WorldLink.strike(self, target)


## Hook: the plain hit lands.
func _strike(target: Node3D) -> void:
	var hit: Hit = Hit.make(damage, DamageType.Kind.PHYSICAL, HitQuery.center_of(self), self)
	if status != null and _random.randf() < status_chance:
		hit.status = status
	Stats.find_in(target).take_hit(hit)
	if knockback > 0.0:
		var away: Vector3 = (target.global_position - global_position) * Vector3(1.0, 0.0, 1.0)
		Knockback.push(target, away.normalized() * knockback + Vector3.UP * knockback * 0.45)


## Hook: after the body moved this tick.
func _after_move(_delta: float) -> void:
	pass


## Hook: drops what it began, when stunned, thrown or knocked out.
func _cancel() -> void:
	_hit_in = -1.0
	_dash_crouch = 0.0
	_dash_left = 0.0


## Hook: how far the body leans, in radians: negative forward, positive back. Only looks.
func _lean() -> float:
	if _dash_crouch > 0.0:
		return 0.25
	return -0.55 if _dash_left > 0.0 else 0.0


## A melee hit landed (in the attacker's tick): one that takes enough of its health interrupts it.
func _on_melee_taken(amount: float) -> void:
	var share: float = amount / _stats.total_max_health()
	if poise <= 0.0 or is_rising() or share < poise:
		return
	_stagger_left = maxf(_stagger_left, minf(stagger_time + stagger_per_share * (share - poise), stagger_most))
	_stagger_whole = _stagger_left
	_cancel()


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
	WorldLink.explode(get_parent(), global_position + Vector3.UP * 0.2, 0.9, dirt_colors)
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

class_name WorldLink
extends Node
## The world of a game with friends, beside the [NetSession] (its child "World"). The host runs it: enemies,
## familiars, rooms, what stands in the map, crates, what lies on the ground. The others only show it, a tenth of a second late
## ([NetClock]), and say what their players do to it. Four kinds of messages carry that:
##
## - [method ask]: do this to something, sent to the machine that decides about it (a hit, a push, a status).
## - [method tell]: this just happened to something of the host's, shown everywhere (a hit, a shot, a death).
## - states: where enemies and crates are and what they do, [constant STATE_TICKS] ticks apart.
## - sights ([method explode], [method ring], [method bolt], [method sound]): looks and sounds that nothing
##   depends on.
##
## Without friends all of these only do what they do here. Everything that arrives is checked.

## Ticks between two states.
const STATE_TICKS: int = 3
## Ticks between two looks at what runs on, and what is left of, those that stand in the map.
const CARRIER_TICKS: int = 30
## Every this many ticks crates at rest are told too.
const REST_TICKS: int = 120
## Bytes after which a message of states is sent, so that each fits one packet.
const FULL: int = 1100
const MAX_ENEMIES: int = 400
const MAX_WAITING: int = 2048
const MAX_VALUES: int = 24
const MAX_XP: float = 100000.0
## Two states further apart than this are a jump to another place, not a way.
const JUMP_DISTANCE: float = 6.0
const FARTHEST: float = 100000.0
## Rooms, boss encounters and things that stay as they were left. They have [code]net_state()[/code], an array that
## says how they are (empty for as they came), and [code]take_net_state(state)[/code].
const STATE_GROUP: StringName = &"net_state"


## An enemy at one moment.
class State extends RefCounted:
	var time: float = 0.0
	var id: int = 0
	var position: Vector3 = Vector3.ZERO
	var velocity: Vector3 = Vector3.ZERO
	var yaw: float = 0.0
	var health: float = 0.0
	var values: PackedFloat32Array = []


var session: NetSession

## The host's enemies by their number, which is the same everywhere.
var enemies: Dictionary[int, Enemy] = {}
## The items on the ground by their number, the same.
var items: Dictionary[int, WorldItem] = {}
## Bytes of states told so far, for measuring.
var told_bytes: int = 0

var _map: Node
var _shell: GameShell
var _ticks: int = 0
var _next_id: int = 1
var _next_item: int = 1
var _next_thing: int = 1
## Enemies that came this tick and are not told yet.
var _new: Array[Enemy] = []
## Portals and chests that came during the game, see [method bring]. Some may be gone.
var _things: Array = []
var _new_things: Array[Node3D] = []
## Whose statuses changed since they were told.
var _changed: Array[Statuses] = []
## Those who stand in the map and carry statuses (dummies, turrets), with the health told last.
var _carriers: Dictionary[Statuses, float] = {}
var _props: Array[PhysicsProp] = []

## For a guest: where the host's crates are, what is told of each enemy and not passed yet, and what happened to
## enemies and is not shown yet, each [when, reference, kind, arguments].
var _prop_places: Dictionary[PhysicsProp, Transform3D] = {}
var _clock: NetClock = NetClock.new()
var _states: Dictionary[int, Array] = {}
var _moments: Array[Array] = []


# --- For the game ---

## The world of the game with friends, or null.
static func current() -> WorldLink:
	return NetSession.current.world if NetSession.current != null else null


## Asks the machine that decides about [param node] to do something to it; null asks the host. See [method _do]
## for what there is. Anything else goes to the node's own [code]take_ask(by, what, args)[/code].
static func ask(node: Node, what: StringName, args: Array = []) -> void:
	var world: WorldLink = current()
	if world == null or not is_instance_valid(world._map):
		return
	var to: int = world.machine_of(node)
	var known_as: String = world.ref(node)
	if to != 0 and to != world.multiplayer.get_unique_id() and (node == null or not known_as.is_empty()):
		world.session.post(to, &"_take_ask", [known_as, String(what), args], true, world)


## The host says that something happened to a thing of its world, for that thing's own
## [code]take_moment(kind, args)[/code] on the other machines, or one of the kinds of [method _play]. Does nothing
## elsewhere. [param except] is a machine that has shown it already.
static func tell(node: Node, kind: StringName, args: Array = [], except: int = 0) -> void:
	var world: WorldLink = current()
	if world == null or not world.session.is_hosting or node is Player or not NetSession.decides(node):
		return
	# Nobody can be told of one they have not heard of.
	world._tell_new()
	var known_as: String = world.ref(node)
	for id: int in world.session.guests:
		if id != except and not known_as.is_empty():
			world.session.post(id, &"_take_moment", [world.session.time, known_as, String(kind), args], true, world)


## An attack of an enemy of the host's lands on [param target], whom another machine decides about: that one looks
## again whether it reaches.
static func strike(enemy: Enemy, target: Node3D) -> void:
	var world: WorldLink = current()
	var to: int = world.machine_of(target) if world != null and world.session.is_hosting else 0
	if to != 0:
		world.session.post(to, &"_take_moment", [world.session.time, world.ref(enemy), "strike", [world.ref(target)]], true, world)


## The host says how something of [constant STATE_GROUP] is now.
static func tell_state(node: Node) -> void:
	var world: WorldLink = current()
	if world != null and world.session.is_hosting and is_instance_valid(world._map):
		world._tell_new()
		for id: int in world.session.guests:
			world.session.post(id, &"_take_state", [world.ref(node), node.call(&"net_state")], true, world)


## Adds something of [constant STATE_GROUP] to the map during the game, like a portal home or a boss's chest: everyone
## gets it, also those who come later. Only where the world is decided about; put it in its place at once.
static func bring(thing_brought: Node3D, parent: Node) -> void:
	var world: WorldLink = current()
	if world != null and world.session.is_hosting and is_instance_valid(world._map):
		thing_brought.name = "Brought%d" % world._next_thing
		world._next_thing += 1
		world._things.append(thing_brought)
		world._new_things.append(thing_brought)
	parent.add_child(thing_brought)


## A player found something: it goes into their records, on their machine.
static func found(finder: Node3D, item: ItemInstance) -> void:
	var records: Records = Records.find_in(finder)
	if records != null and NetSession.decides(finder):
		records.found(item)
	elif records != null:
		_tell_player(finder as Player, &"_take_found", [CharacterSave.item_dict(item)])


## A player gets experience, on their machine.
static func give_xp(player: Node3D, amount: float) -> void:
	if NetSession.decides(player):
		Progression.find_in(player).add_xp(amount)
	else:
		_tell_player(player as Player, &"_take_xp", [amount])


static func _tell_player(player: Player, method: StringName, args: Array) -> void:
	var world: WorldLink = current()
	if world != null and world.session.is_hosting and world.session.id_of(player) != 0:
		world.session.post(world.session.id_of(player), method, args, true, world)


## The thing a reference from another machine means, or null.
static func find(known_as: String) -> Node:
	return current().thing(known_as) if current() != null else null


## Shows an explosion here and on every other machine, see [method Explosion.spawn]. Only for what is worked out on
## one machine: where every machine does the same, like with a shot and its copies, each shows its own.
static func explode(parent: Node, point: Vector3, radius: float, colors: PackedColorArray = PackedColorArray()) -> void:
	Explosion.spawn(parent, point, radius, colors)
	_show(&"explosion", [point, radius, colors])


## The same for a [Pulse].
static func ring(parent: Node, point: Vector3, radius: float, color: Color) -> void:
	Pulse.spawn(parent, point, radius, color)
	_show(&"ring", [point, radius, color])


## The same for a [LightningArc].
static func bolt(parent: Node, from: Vector3, to: Vector3) -> void:
	LightningArc.spawn(parent, from, to)
	_show(&"bolt", [from, to])


## The same for a sound that is no player's, following [param body] here.
static func sound(chip: ChipSound, body: Node3D, pitch: float = 1.0) -> void:
	sound_at(chip, body, body.global_position, pitch)


## The same for a sound at a point.
static func sound_at(chip: ChipSound, parent: Node, point: Vector3, pitch: float = 1.0) -> void:
	chip.play_at(parent, point, pitch)
	_show(&"sound", [NetCheck.name_of(chip, NetCheck.SOUNDS), point, pitch])


static func _show(kind: StringName, args: Array) -> void:
	var world: WorldLink = current()
	if world != null and is_instance_valid(world._map):
		for id: int in world.session.guests:
			world.session.post(id, &"_take_sight", [String(kind), args], true, world)


## The own player hits something another machine decides about: that one is asked to take it, and it is shown here
## at once. Hits of anyone else are worked out elsewhere.
static func send_hit(victim: Stats, hit: Hit) -> void:
	if _is_own(hit.attacker):
		ask(victim.get_parent(), &"hit", [hit.told()])
		victim.show_hit(hit)


## The same for a status.
static func send_status(victim: Stats, status: StatusData, attacker: Node3D, power: float, quality: ItemQuality, duration_scale: float) -> void:
	if _is_own(attacker):
		var rank: int = quality.rank if quality != null else 0
		# One without a file was made for a tier from the one with its id, see [method StatusData.at_tier].
		ask(victim.get_parent(), &"status", [String(status.id), status.resource_path.is_empty(), power, rank, duration_scale])


static func _is_own(attacker: Variant) -> bool:
	var world: WorldLink = current()
	return world != null and is_instance_valid(attacker) and is_instance_valid(world._shell) and attacker == world._shell.get_player()


## A friend's hit landed here: their machine gives them what it earned.
static func reward(friend: Player, victim: Stats, hit: Hit, taken: float, killed: bool) -> void:
	var world: WorldLink = current()
	var to: int = world.session.id_of(friend) if world != null else 0
	if to != 0:
		# What the victim carries now comes first, so that marks are there when they are counted.
		world._tell_statuses()
		world.session.post(to, &"_take_reward", [world.ref(victim.get_parent()), hit.told(), taken, killed], true, world)


## Something was shot here: everyone else launches a copy, see [method play_shot].
static func tell_shot(shot: ProjectileData, start: Vector3, muzzle: Vector3, direction: Vector3, shooter: Node3D, hit: Hit) -> void:
	var world: WorldLink = current()
	if world == null or not is_instance_valid(world._map):
		return
	var file: String = shot.origin if not shot.origin.is_empty() else shot.resource_path
	var by: Node3D = hit.attacker if is_instance_valid(hit.attacker) else null
	var args: Array = [NetCheck.name_in(file, NetCheck.SHOTS), shot.origin_factor, start, muzzle, direction, world.ref(shooter), world.ref(by), hit.told()]
	if _is_own(by):
		world.session.tell_event(&"shot", args)
	else:
		tell(shooter, &"shot", args)


# --- Who is who ---

## Returns the machine that decides about something, or 0 for nobody's here.
func machine_of(node: Node) -> int:
	if node is Player:
		return session.id_of(node as Player)
	var build: Build = Build.find_in(node) if node != null else null
	if build != null:
		return session.id_of(build.owner_player) if is_instance_valid(build.owner_player) else 0
	return NetSession.HOST_ID


## How something is called in messages: players and enemies by their number, the rest by its way from the map,
## which has the same names on every machine. Empty for nothing.
func ref(node: Node) -> String:
	if node == null or not is_instance_valid(_map):
		return ""
	if node is Player and session.id_of(node as Player) != 0:
		return "p:%d" % session.id_of(node as Player)
	if node is Enemy:
		return "e:%d" % (node as Enemy).told_id
	if node is WorldItem:
		return "i:%d" % (node as WorldItem).told_id
	return String(_map.get_path_to(node)) if node == _map or _map.is_ancestor_of(node) else ""


## The thing called so here, or null.
func thing(known_as: String) -> Node:
	if known_as.is_empty() or known_as.length() > 256 or not is_instance_valid(_map):
		return null
	if known_as.begins_with("p:"):
		return session.player_of(int(known_as.substr(2)))
	if known_as.begins_with("e:"):
		var enemy: Enemy = enemies.get(int(known_as.substr(2)))
		return enemy if is_instance_valid(enemy) else null
	if known_as.begins_with("i:"):
		return items.get(int(known_as.substr(2)))
	if known_as.begins_with("/") or known_as.contains("..") or known_as.contains(":"):
		return null
	return _map.get_node_or_null(NodePath(known_as))


# --- The map ---

## The map of a shell is played now.
func enter(shell: GameShell) -> void:
	_shell = shell
	_map = shell.get_parent()
	enemies.clear()
	items.clear()
	_new.clear()
	_things.clear()
	_new_things.clear()
	_changed.clear()
	_carriers.clear()
	_props.clear()
	_prop_places.clear()
	_states.clear()
	_moments.clear()
	_clock = NetClock.new()
	# Once all of it is there.
	_take_stock.call_deferred()


func _take_stock() -> void:
	if not is_instance_valid(_map) or NetSession.current != session:
		return
	for node: Node in _map.find_children("*", "PhysicsProp", true, false):
		_props.append(node as PhysicsProp)
		if NetSession.is_guest():
			(node as PhysicsProp).freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
			(node as PhysicsProp).freeze = true
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		if session.is_hosting:
			(node as WorldItem).told_id = 0
			lay(node as WorldItem)
		elif (node as WorldItem).told_id == 0 and NetSession.is_guest():
			# Put there with the map: the host tells of its own.
			node.queue_free()
	if not session.is_hosting:
		return
	for node: Node in _map.find_children("*", "Stats", true, false):
		var body: Node = node.get_parent()
		var enemy: Enemy = body as Enemy
		if enemy != null:
			if not enemies.values().has(enemy):
				# From a game before this one.
				enemy.told_id = 0
				meet(enemy)
		elif not body is Player and Build.find_in(body) == null:
			_listen(node as Stats)
			if Statuses.find_in(body) != null:
				_carriers[Statuses.find_in(body)] = (node as Stats).health


## The map is left.
func leave() -> void:
	_map = null
	_shell = null


## The game is over and the map stays, like an estate one was visiting: it is the own one now.
func let_go() -> void:
	if is_instance_valid(_map) and not session.is_hosting and not session.invitation.is_empty():
		for enemy: Variant in enemies.values():
			# One may be gone since the last tick.
			if is_instance_valid(enemy):
				(enemy as Enemy).queue_free()
		# They lie on in the host's map.
		for world_item: WorldItem in items.values():
			world_item.take()
		for node: Node in _map.find_children("*", "Stats", true, false):
			if not node.get_parent() is Player:
				(node as Stats).mirrored = false
		for prop: PhysicsProp in _props:
			if is_instance_valid(prop):
				prop.freeze = false
	leave()


## An enemy is there. The host gives it a number and tells everyone; on other machines only told ones may be.
func meet(enemy: Enemy) -> void:
	if enemy.told_id != 0:
		return
	if NetSession.is_guest():
		enemy.queue_free()
	elif session.is_hosting and is_instance_valid(_map):
		enemy.told_id = _next_id
		_next_id += 1
		enemies[enemy.told_id] = enemy
		_new.append(enemy)
		enemy.tree_exiting.connect(_on_enemy_gone.bind(enemy.told_id), CONNECT_ONE_SHOT)
		_listen(Stats.find_in(enemy))


func _on_enemy_gone(id: int) -> void:
	if enemies.has(id) and is_instance_valid(_map):
		tell(enemies[id], &"gone")
	enemies.erase(id)


## Something lies on the ground of the host's world: it gets a number, and everyone is told.
func lay(world_item: WorldItem) -> void:
	if session.is_hosting and is_instance_valid(_map) and world_item.told_id == 0:
		_keep(world_item, _next_item)
		_next_item += 1
		for id: int in session.guests:
			_tell_item(world_item, id)


func _keep(world_item: WorldItem, number: int) -> void:
	world_item.told_id = number
	items[number] = world_item
	world_item.tree_exiting.connect(_on_item_gone.bind(number), CONNECT_ONE_SHOT)


func _on_item_gone(number: int) -> void:
	if items.has(number) and is_instance_valid(_map):
		tell(items[number], &"gone")
	items.erase(number)


## What hits do to it, and what it carries, is told.
func _listen(stats: Stats) -> void:
	var body: Node = stats.get_parent()
	stats.damaged.connect(func(amount: float, type: DamageType.Kind, critical: bool) -> void: tell(body, &"damaged", [amount, type, critical], stats.shown_by))
	stats.struck.connect(func(source: Vector3, type: DamageType.Kind, critical: bool) -> void: tell(body, &"struck", [source, type, critical], stats.shown_by))
	stats.dodged.connect(func() -> void: tell(body, &"dodged"))
	stats.died.connect(_on_died.bind(stats))
	var statuses: Statuses = Statuses.find_in(body)
	if statuses != null:
		for changes: Signal in [statuses.started, statuses.ended, statuses.restacked]:
			changes.connect(_on_statuses_changed.bind(statuses))


func _on_died(stats: Stats) -> void:
	var killer: Player = stats.get_last_attacker() as Player
	tell(stats.get_parent(), &"died", [session.id_of(killer) if killer != null else 0])


func _on_statuses_changed(_status: StatusData, statuses: Statuses) -> void:
	if not statuses in _changed:
		_changed.append(statuses)


## Someone has come in: how everything is here.
func greet(id: int) -> void:
	_tell_new()
	for enemy: Enemy in enemies.values():
		_tell_enemy(enemy, id)
		_tell_statuses_of(Statuses.find_in(enemy), id)
	for statuses: Statuses in _carriers:
		_tell_statuses_of(statuses, id)
		_tell_health(statuses, id)
	for brought: Variant in _things:
		if is_instance_valid(brought):
			_tell_thing(brought as Node3D, id)
	for world_item: WorldItem in items.values():
		_tell_item(world_item, id)
	for node: Node in get_tree().get_nodes_in_group(STATE_GROUP):
		var state: Array = node.call(&"net_state")
		if not state.is_empty():
			session.post(id, &"_take_state", [ref(node), state], true, self)


# --- The host tells ---

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_map):
		return
	_ticks += 1
	if session.is_hosting:
		_tell_new()
		_tell_statuses()
		if _ticks % STATE_TICKS == 0 and not session.guests.is_empty():
			_tell_enemies()
			_tell_props(_ticks % REST_TICKS == 0)
		if _ticks % CARRIER_TICKS == 0:
			_tell_carriers()
	elif NetSession.is_guest():
		_clock.advance(delta)
		_show_props()
		_show_enemies(delta)
		while not _moments.is_empty() and _moments[0][0] <= _clock.moment():
			var moment: Array = _moments.pop_front()
			_play(moment[1] as String, StringName(moment[2] as String), moment[3] as Array)


func _tell_new() -> void:
	var told: Array[Enemy] = _new
	_new = []
	for enemy: Enemy in told:
		if is_instance_valid(enemy) and enemy.is_inside_tree():
			for id: int in session.guests:
				_tell_enemy(enemy, id)
	var brought: Array[Node3D] = _new_things
	_new_things = []
	for each: Variant in brought:
		# One may be gone since.
		if is_instance_valid(each):
			for id: int in session.guests:
				_tell_thing(each as Node3D, id)


func _tell_thing(brought: Node3D, id: int) -> void:
	session.post(id, &"_take_thing", [brought.scene_file_path, ref(brought.get_parent()), String(brought.name), brought.global_transform], true, self)
	session.post(id, &"_take_state", [ref(brought), brought.call(&"net_state")], true, self)


func _tell_item(world_item: WorldItem, id: int) -> void:
	var where: Vector3 = world_item.global_position
	var args: Array = [world_item.told_id, ref(world_item.get_parent()), CharacterSave.item_dict(world_item.item), where, world_item.time_left, world_item.flies_from()]
	session.post(id, &"_take_item", args, true, self)


func _tell_enemy(enemy: Enemy, id: int) -> void:
	var data: Dictionary = enemy.net_birth()
	var state: StreamPeerBuffer = StreamPeerBuffer.new()
	_put_state(state, enemy)
	data["scene"] = enemy.scene_file_path
	data["parent"] = ref(enemy.get_parent())
	data["state"] = state.data_array
	session.post(id, &"_take_enemy", [data], true, self)


func _put_state(out: StreamPeerBuffer, enemy: Enemy) -> void:
	out.put_u16(enemy.told_id)
	for axis: int in 3:
		out.put_float(enemy.global_position[axis])
	for axis: int in 3:
		out.put_half(enemy.velocity[axis])
	out.put_half(wrapf(enemy.facing_yaw, -PI, PI))
	out.put_float(Stats.find_in(enemy).health)
	var values: PackedFloat32Array = enemy.net_values()
	out.put_u8(values.size())
	for value: float in values:
		# Below 0 often means "not now". A countdown that ends a hair below it would arrive as 0.
		out.put_half(minf(value, -0.001) if value < 0.0 else value)


## Every enemy that is awake and not paused. Also sent without any, for the clocks of the others.
func _tell_enemies() -> void:
	var out: StreamPeerBuffer = _begin_states()
	for enemy: Enemy in enemies.values():
		if enemy.dormant or not enemy.can_process():
			continue
		_put_state(out, enemy)
		if out.get_size() > FULL:
			_send_states(&"_take_enemies", out)
			out = _begin_states()
	_send_states(&"_take_enemies", out)


func _begin_states() -> StreamPeerBuffer:
	var out: StreamPeerBuffer = StreamPeerBuffer.new()
	out.put_u32(roundi(session.time * 1000.0))
	return out


func _send_states(method: StringName, out: StreamPeerBuffer) -> void:
	for id: int in session.guests:
		told_bytes += out.get_size()
		session.post(id, method, [out.data_array], false, self)


func _tell_props(with_resting: bool) -> void:
	var out: StreamPeerBuffer = StreamPeerBuffer.new()
	for i: int in _props.size():
		var prop: PhysicsProp = _props[i]
		if not is_instance_valid(prop) or (prop.sleeping and not with_resting):
			continue
		out.put_u16(i)
		for axis: int in 3:
			out.put_float(prop.global_position[axis])
		var turn: Quaternion = prop.global_basis.get_rotation_quaternion()
		for part: float in [turn.x, turn.y, turn.z, turn.w]:
			out.put_half(part)
		if out.get_size() > FULL:
			_send_states(&"_take_props", out)
			out = StreamPeerBuffer.new()
	if out.get_size() > 0:
		_send_states(&"_take_props", out)


func _tell_statuses() -> void:
	var told: Array[Statuses] = _changed
	_changed = []
	for statuses: Statuses in told:
		if is_instance_valid(statuses) and statuses.is_inside_tree():
			for id: int in session.guests:
				_tell_statuses_of(statuses, id)


func _tell_statuses_of(statuses: Statuses, id: int) -> void:
	if statuses != null:
		session.post(id, &"_take_statuses", [ref(statuses.get_parent()), PlayerLink.told(statuses, session)], true, self)


func _tell_health(statuses: Statuses, id: int) -> void:
	session.post(id, &"_take_health", [ref(statuses.get_parent()), statuses.stats.health], true, self)


## What statuses do not say themselves: that their time began anew. And the health of what stands in the map.
func _tell_carriers() -> void:
	for enemy: Enemy in enemies.values():
		var statuses: Statuses = Statuses.find_in(enemy)
		if statuses != null and not statuses.all().is_empty():
			_on_statuses_changed(null, statuses)
	for statuses: Statuses in _carriers:
		if not is_instance_valid(statuses):
			continue
		if not statuses.all().is_empty():
			_on_statuses_changed(null, statuses)
		if statuses.stats.health != _carriers[statuses]:
			_carriers[statuses] = statuses.stats.health
			for id: int in session.guests:
				_tell_health(statuses, id)


# --- A guest shows ---

@rpc("authority", "reliable")
func _take_enemy(data: Dictionary) -> void:
	var parent: Node3D = thing(str(data.get("parent", ""))) as Node3D
	var from: StreamPeerBuffer = StreamPeerBuffer.new()
	from.data_array = data["state"] if data.get("state") is PackedByteArray else PackedByteArray()
	var state: State = _read_state(from)
	if not NetSession.is_guest() or parent == null or state == null or enemies.has(state.id) or enemies.size() >= MAX_ENEMIES:
		return
	var enemy: Enemy = NetCheck.enemy_of(str(data.get("scene", ""))) as Enemy
	if enemy == null:
		return
	enemy.told_id = state.id
	enemies[state.id] = enemy
	enemy.take_net_birth(data)
	enemy.position = parent.to_local(state.position)
	parent.add_child(enemy)
	enemy.reset_physics_interpolation()
	if enemy.dormant:
		# It does nothing until the host says it rises.
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		enemy.take_net_state(state.position, state.velocity, state.yaw, state.health, state.values)


## Something lies on the ground of the host's world.
@rpc("authority", "reliable")
func _take_item(number: int, parent_known_as: String, told: Dictionary, where: Vector3, time_left: float, from: Vector3) -> void:
	var parent: Node = thing(parent_known_as) if NetSession.is_guest() else null
	var item: ItemInstance = CharacterSave.item_from(told)
	if parent == null or item == null or number <= 0 or items.has(number) or items.size() >= MAX_WAITING:
		return
	if where.is_finite() and from.is_finite() and is_finite(time_left):
		_keep(WorldItem.put(parent, item, where, maxf(time_left, 0.0), from), number)


## The host has given the own player something that it asked for.
@rpc("authority", "reliable")
func _take_given(told: Dictionary, wears: bool) -> void:
	var item: ItemInstance = CharacterSave.item_from(told)
	if item != null and NetSession.is_guest() and is_instance_valid(_shell):
		_shell.get_player().interactor.receive(item, wears)


@rpc("authority", "reliable")
func _take_found(told: Dictionary) -> void:
	var item: ItemInstance = CharacterSave.item_from(told)
	if item != null and is_instance_valid(_shell):
		_shell.get_player().records.found(item)


@rpc("authority", "reliable")
func _take_xp(amount: float) -> void:
	if is_finite(amount) and is_instance_valid(_shell) and not _shell.get_player().is_gone:
		_shell.get_player().progression.add_xp(clampf(amount, 0.0, MAX_XP))


## A portal or a chest that came during the game, see [method bring]. Its state follows.
@rpc("authority", "reliable")
func _take_thing(scene: String, parent_known_as: String, called: String, place: Transform3D) -> void:
	var parent: Node = thing(parent_known_as) if NetSession.is_guest() else null
	if parent == null or not called.is_valid_ascii_identifier() or parent.has_node(NodePath(called)) or not place.is_finite():
		return
	var brought: Interactable = NetCheck.interactable_of(scene)
	if brought != null:
		brought.name = called
		parent.add_child(brought)
		brought.global_transform = place


@rpc("authority", "unreliable")
func _take_enemies(bytes: PackedByteArray) -> void:
	if not NetSession.is_guest() or bytes.size() < 4:
		return
	var from: StreamPeerBuffer = StreamPeerBuffer.new()
	from.data_array = bytes
	var at: float = from.get_u32() / 1000.0
	_clock.hear(at)
	while from.get_available_bytes() > 0:
		var state: State = _read_state(from)
		if state == null:
			return
		state.time = at
		if not enemies.has(state.id):
			continue
		var waiting: Array = _states.get_or_add(state.id, [])
		var index: int = waiting.size()
		while index > 0 and (waiting[index - 1] as State).time > at:
			index -= 1
		# What is older than the one shown is of no use any more.
		if index > 0 or waiting.is_empty():
			waiting.insert(index, state)


## Reads one state, or returns null if anything is off.
func _read_state(from: StreamPeerBuffer) -> State:
	if from.get_available_bytes() < 27:
		return null
	var state: State = State.new()
	state.id = from.get_u16()
	state.position = Vector3(from.get_float(), from.get_float(), from.get_float())
	state.velocity = Vector3(from.get_half(), from.get_half(), from.get_half())
	state.yaw = from.get_half()
	state.health = from.get_float()
	var count: int = from.get_u8()
	if count > MAX_VALUES or from.get_available_bytes() < count * 2:
		return null
	for i: int in count:
		var value: float = from.get_half()
		state.values.append(value if not is_nan(value) else 0.0)
	var is_there: bool = state.id > 0 and state.position.is_finite() and state.position.length() < FARTHEST
	return state if is_there and state.velocity.is_finite() and is_finite(state.yaw) and is_finite(state.health) else null


func _show_enemies(delta: float) -> void:
	var now: float = _clock.moment()
	for id: int in enemies.keys():
		var enemy: Enemy = enemies[id]
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			enemies.erase(id)
			_states.erase(id)
			continue
		var waiting: Array = _states.get(id, [])
		while waiting.size() > 1 and (waiting[1] as State).time <= now:
			waiting.pop_front()
		if waiting.is_empty():
			continue
		var first: State = waiting[0]
		var next: State = waiting[1] if waiting.size() > 1 else first
		var share: float = clampf((now - first.time) / maxf(next.time - first.time, 0.001), 0.0, 1.0)
		if first.position.distance_to(next.position) > JUMP_DISTANCE:
			share = 0.0
		enemy.take_net_state(first.position.lerp(next.position, share), first.velocity, lerp_angle(first.yaw, next.yaw, share), first.health, first.values)
		enemy.follow(delta)


@rpc("authority", "unreliable")
func _take_props(bytes: PackedByteArray) -> void:
	if not NetSession.is_guest() or bytes.size() % 22 != 0:
		return
	var from: StreamPeerBuffer = StreamPeerBuffer.new()
	from.data_array = bytes
	while from.get_available_bytes() > 0:
		var index: int = from.get_u16()
		var place: Vector3 = Vector3(from.get_float(), from.get_float(), from.get_float())
		var turn: Quaternion = Quaternion(from.get_half(), from.get_half(), from.get_half(), from.get_half())
		if index < _props.size() and place.is_finite() and place.length() < FARTHEST and turn.is_finite() and turn.length() > 0.5:
			_prop_places[_props[index]] = Transform3D(Basis(turn.normalized()), place)


## Crates glide to where they were last told.
func _show_props() -> void:
	for prop: PhysicsProp in _prop_places:
		if is_instance_valid(prop):
			var place: Transform3D = _prop_places[prop]
			var is_far: bool = prop.global_position.distance_to(place.origin) > JUMP_DISTANCE
			prop.global_transform = place if is_far else prop.global_transform.interpolate_with(place, 0.3)
			if is_far:
				prop.reset_physics_interpolation()


## The stats of something of the host's world that is shown here, or null.
func _shown_stats(known_as: String) -> Stats:
	var node: Node = thing(known_as) if NetSession.is_guest() else null
	var stats: Stats = Stats.find_in(node) if node != null and not node is Player else null
	return stats if stats != null and stats.mirrored else null


@rpc("authority", "reliable")
func _take_statuses(known_as: String, all: Array) -> void:
	var stats: Stats = _shown_stats(known_as)
	var statuses: Statuses = Statuses.find_in(stats.get_parent()) if stats != null else null
	if statuses != null:
		statuses.show_all(PlayerMirror.statuses_from(all, session))


@rpc("authority", "reliable")
func _take_health(known_as: String, health: float) -> void:
	var stats: Stats = _shown_stats(known_as)
	if stats != null and is_finite(health):
		stats.show_values(health, stats.armor, stats.gloop, false)


@rpc("authority", "reliable")
func _take_state(known_as: String, state: Array) -> void:
	var node: Node = thing(known_as) if NetSession.is_guest() else null
	if node != null and node.is_in_group(STATE_GROUP):
		node.call(&"take_net_state", state)


## What happens to enemies waits until they are shown where it happened, the rest is shown at once.
@rpc("authority", "reliable")
func _take_moment(at: float, known_as: String, kind: String, args: Array) -> void:
	if not NetSession.is_guest() or not is_finite(at):
		return
	if not known_as.begins_with("e:"):
		_play(known_as, StringName(kind), args)
	elif _moments.size() < MAX_WAITING:
		_moments.append([at, known_as, kind, args])


func _play(known_as: String, kind: StringName, args: Array) -> void:
	var node: Node = thing(known_as)
	if node == null or node is Player:
		return
	var stats: Stats = _shown_stats(known_as)
	match kind:
		&"gone":
			if node is Enemy:
				node.queue_free()
			elif node is WorldItem:
				(node as WorldItem).take()
		&"shot":
			play_shot(args, null)
		&"died" when NetCheck.fits(args, [TYPE_INT]):
			if stats != null:
				stats.show_death(session.player_of(args[0]) if args[0] != 0 else null)
		_:
			if (stats == null or not PlayerMirror.play_on(stats, kind, args)) and node.has_method(&"take_moment"):
				node.call(&"take_moment", kind, args)


## Launches a copy of a shot told by [method tell_shot]. [param by] is the player whose machine told it, null for a
## shot of the world.
func play_shot(args: Array, by: Player) -> void:
	if not NetCheck.fits(args, [TYPE_STRING, TYPE_FLOAT, TYPE_VECTOR3, TYPE_VECTOR3, TYPE_VECTOR3, TYPE_STRING, TYPE_STRING, TYPE_ARRAY]):
		return
	var shot: ProjectileData = NetCheck.resource_of(NetCheck.SHOTS, args[0]) as ProjectileData
	var shooter: CollisionObject3D = thing(args[5]) as CollisionObject3D
	var attacker: Node3D = by if by != null else thing(args[6]) as Node3D
	var hit: Hit = Hit.from_told(args[7], attacker)
	if shot == null or shooter == null or hit == null or (args[4] as Vector3).is_zero_approx() or (by == null and attacker is Player):
		return
	Projectile.launch(shooter.get_parent(), shot.ranged(clampf(args[1], 0.1, 20.0)), args[2], args[3], args[4], shooter, hit, true)


@rpc("any_peer", "reliable")
func _take_sight(kind: String, args: Array) -> void:
	if not session.guests.has(multiplayer.get_remote_sender_id()) or not is_instance_valid(_shell):
		return
	match kind:
		"explosion" when NetCheck.fits(args, [TYPE_VECTOR3, TYPE_FLOAT, TYPE_PACKED_COLOR_ARRAY]):
			Explosion.spawn(_shell, args[0], clampf(args[1], 0.05, 20.0), args[2])
		"ring" when NetCheck.fits(args, [TYPE_VECTOR3, TYPE_FLOAT, TYPE_COLOR]):
			Pulse.spawn(_shell, args[0], clampf(args[1], 0.05, 60.0), args[2])
		"bolt" when NetCheck.fits(args, [TYPE_VECTOR3, TYPE_VECTOR3]):
			LightningArc.spawn(_shell, args[0], args[1])
		"sound" when NetCheck.fits(args, [TYPE_STRING, TYPE_VECTOR3, TYPE_FLOAT]):
			var chip: ChipSound = NetCheck.resource_of(NetCheck.SOUNDS, args[0]) as ChipSound
			if chip != null:
				chip.play_at(_shell, args[1], clampf(args[2], 0.25, 4.0))


# --- Asking each other ---

## A friend's player does something to what this machine decides about.
@rpc("any_peer", "reliable")
func _take_ask(known_as: String, what: String, args: Array) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	var by: Player = session.player_of(sender) if session.guests.has(sender) else null
	var node: Node = thing(known_as)
	if by == null or not is_instance_valid(_map):
		return
	if node != null and NetSession.decides(node):
		_do(node, by, what, args, sender)
	elif known_as.is_empty() and session.is_hosting:
		_do_in_world(by, what, args)


func _do(node: Node, by: Player, what: String, args: Array, sender: int) -> void:
	var stats: Stats = Stats.find_in(node)
	var statuses: Statuses = Statuses.find_in(node)
	match what:
		"hit" when NetCheck.fits(args, [TYPE_ARRAY]) and stats != null and not node is Player:
			var hit: Hit = Hit.from_told(args[0], by)
			if hit != null and not (node is Enemy and (node as Enemy).is_rising()):
				hit.shown_by = sender
				stats.take_hit(hit)
		"status" when NetCheck.fits(args, [TYPE_STRING, TYPE_BOOL, TYPE_FLOAT, TYPE_INT, TYPE_FLOAT]) and statuses != null:
			var status: StatusData = NetCheck.resource_of(NetCheck.STATUSES, args[0]) as StatusData
			var quality: ItemQuality = ItemQuality.all()[clampi(args[3], 0, ItemQuality.all().size() - 1)]
			if status == null:
				return
			if not status.is_good:
				stats.enter_combat()
			if args[1]:
				statuses.apply_best(status.at_tier(quality), by, quality)
			else:
				statuses.apply(status, by, clampf(args[2], 0.0, 1000.0), quality, clampf(args[4], 0.0, 100.0))
		"use_up" when NetCheck.fits(args, [TYPE_STRING, TYPE_INT]) and statuses != null:
			statuses.use_up(StringName(args[0] as String), maxi(args[1], 0))
		"push" when NetCheck.fits(args, [TYPE_VECTOR3]):
			Knockback.push(node as Node3D, (args[0] as Vector3).limit_length(Knockback.MAX_SPEED * 2.0))
		"throw" when NetCheck.fits(args, [TYPE_VECTOR3, TYPE_FLOAT]):
			Knockback.throw_to(node as Node3D, args[0], clampf(args[1], 0.05, 5.0))
		"help" when node is Player:
			(node as Player).help_up(Player.HELP_TIME)
		"take" when node is WorldItem and NetCheck.fits(args, [TYPE_BOOL]):
			# First come, first served: nothing for whoever asks after that.
			var item: ItemInstance = (node as WorldItem).take()
			if item != null:
				session.post(sender, &"_take_given", [CharacterSave.item_dict(item), args[0]], true, self)
		_:
			if node.has_method(&"take_ask"):
				node.call(&"take_ask", by, StringName(what), args)


## What a friend's player does to nothing that is there yet.
func _do_in_world(by: Player, what: String, args: Array) -> void:
	match what:
		"paint" when NetCheck.fits(args, [TYPE_STRING]):
			var brush: ItemInstance = by.inventory.equipment.get_item(Equipment.Slot.SPECIAL)
			var spell: PaintSpell = NetCheck.resource_of(NetCheck.SPELLS, args[0]) as PaintSpell
			if brush != null and spell != null and spell in (brush.data as SpecialData).moves:
				spell.cast(by, brush)
		"enemy" when NetCheck.fits(args, [TYPE_STRING, TYPE_VECTOR3]):
			# From the creative menu.
			CreativeMenu.put_enemy(_shell, args[0], args[1])
		"lay" when NetCheck.fits(args, [TYPE_DICTIONARY, TYPE_VECTOR3, TYPE_FLOAT, TYPE_VECTOR3]):
			var item: ItemInstance = CharacterSave.item_from(args[0])
			if item != null:
				WorldItem.spawn(_shell, item, args[1], maxf(args[2], 0.0), args[3])
		"portal" when NetCheck.fits(args, [TYPE_STRING]):
			session.party.open_portal(by, args[0])


@rpc("any_peer", "reliable")
func _take_reward(known_as: String, told: Array, taken: float, killed: bool) -> void:
	var node: Node = thing(known_as) if session.guests.has(multiplayer.get_remote_sender_id()) else null
	var victim: Stats = Stats.find_in(node) if node != null and is_instance_valid(_shell) else null
	var hit: Hit = Hit.from_told(told, _shell.get_player()) if victim != null else null
	if hit != null and victim.mirrored and is_finite(taken):
		victim.reward(hit, maxf(taken, 0.0), killed)

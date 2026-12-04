class_name SkeletonThief
extends Enemy
## A fast skeleton after what players carry: a hit of its also takes one item out of the bag (never what is
## worn or in the hotbar), and then it runs. Knocked out, it drops the item where it falls. After
## [member escape_time] it is gone in a puff of smoke, and the item with it.

@export_group("Theft")
@export var flee_speed: float = 6.4
@export var escape_time: float = 20.0
## It shows that it is about to be gone for this long: the item over its head blinks.
@export var last_call: float = 5.0
## Seconds a dropped item lies there.
@export var loot_lifetime: float = 300.0
## Where it shows what it took. Only looks.
@export var trophy_height: float = 2.1
@export var laugh_sound: ChipSound = preload("res://resources/sounds/thief_laugh.tres")
@export var smoke_colors: PackedColorArray = PackedColorArray([Color(0.85, 0.85, 0.9), Color(0.55, 0.55, 0.62), Color(0.2, 0.2, 0.25)])

## What it took, or null.
var loot: ItemInstance
## Seconds until it is gone with it.
var escape_left: float = 0.0

var _flee_goal: Vector3 = Vector3.ZERO
var _flee_wait: float = 0.0
var _trophy: Node3D
var _age: float = 0.0


## Returns true while it runs with something.
func is_fleeing() -> bool:
	return loot != null


func _speed() -> float:
	return flee_speed if is_fleeing() else speed


func _wish(target: Node3D) -> Vector2:
	if not is_fleeing():
		return super(target)
	return _way_to(_flee_goal) if _flat_distance(_flee_goal) > 0.6 else Vector2.ZERO


func _advance_hit(delta: float, target: Node3D) -> void:
	if not is_fleeing():
		super(delta, target)
		return
	escape_left -= delta
	_flee_wait -= delta
	if _flee_wait <= 0.0 or _flat_distance(_flee_goal) <= 0.6:
		_flee_wait = 1.5
		_flee_goal = _far_away()
	if escape_left <= 0.0:
		_escape()


## No dash at anyone while it runs away.
func _advance_dash(delta: float, target: Node3D) -> void:
	super(delta, null if is_fleeing() else target)


func _strike(target: Node3D) -> void:
	super(target)
	var victim: Player = target as Player
	if victim == null or loot != null or _stats.is_dead() or victim.trading.session != null:
		return
	var taken: ItemInstance = victim.inventory.steal(_random)
	if taken == null:
		return
	victim.inventory.message.emit("%s was stolen!" % taken.title())
	WorldLink.sound(laugh_sound, self)
	if NetSession.decides(self):
		_run_off(taken)
	else:
		loot = taken
		WorldLink.ask(self, &"loot", [CharacterSave.item_dict(taken)])


func _run_off(taken: ItemInstance) -> void:
	loot = taken
	escape_left = escape_time
	_flee_wait = 0.0
	WorldLink.tell(self, &"loot", [CharacterSave.item_dict(taken)])


## A friend's machine says what it took from them.
func take_ask(_by: Player, what: StringName, args: Array) -> void:
	var taken: ItemInstance = CharacterSave.item_from(args[0]) if what == &"loot" and args.size() == 1 else null
	if taken != null and loot == null and not is_down():
		_run_off(taken)
	elif taken != null:
		# Knocked out meanwhile, or it has something already.
		_let_fall(taken)


func take_moment(kind: StringName, args: Array) -> void:
	if kind != &"loot":
		super(kind, args)
	elif loot == null and args.size() == 1:
		loot = CharacterSave.item_from(args[0])


func net_birth() -> Dictionary:
	var data: Dictionary = super()
	if loot != null:
		data["loot"] = CharacterSave.item_dict(loot)
	return data


func take_net_birth(data: Dictionary) -> void:
	super(data)
	loot = CharacterSave.item_from(data.get("loot"))


func net_values() -> PackedFloat32Array:
	var values: PackedFloat32Array = super()
	values.append(escape_left)
	return values


func take_net_values(values: PackedFloat32Array) -> void:
	super(values)
	if values.size() > VALUES:
		escape_left = values[VALUES]


## Away from whoever is nearest: in a room the furthest of a few places its paths know, else straight on.
func _far_away() -> Vector3:
	var nearest: Node3D = null
	for body: Node3D in _prey():
		if nearest == null or body.global_position.distance_to(global_position) < nearest.global_position.distance_to(global_position):
			nearest = body
	var from: Vector3 = nearest.global_position if nearest != null else _post
	if room != null and room.paths != null and room.paths.is_ready():
		return room.paths.far_from(from, global_position, _random)
	var away: Vector3 = (global_position - from) * Vector3(1.0, 0.0, 1.0)
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	# Not straight, so it is not pushed against a wall for good.
	return global_position + away.rotated(Vector3.UP, _random.randf_range(-0.9, 0.9)) * 8.0


func _escape() -> void:
	WorldLink.explode(get_parent(), HitQuery.center_of(self), 1.2, smoke_colors)
	loot = null
	queue_free()


func _on_died() -> void:
	if loot != null and NetSession.decides(self):
		_let_fall(loot)
	loot = null
	super()


func _let_fall(item: ItemInstance) -> void:
	WorldItem.spawn(get_parent(), item, DropPoint.find(self, Vector2.ZERO, 0.0), loot_lifetime, HitQuery.center_of(self))


func _process(delta: float) -> void:
	super(delta)
	_age += delta
	if loot != null and _trophy == null:
		_trophy = loot.create_model()
		if _trophy != null:
			_trophy.position = Vector3.UP * trophy_height
			add_child(_trophy)
			VisualLayers.mark_item(_trophy)
	elif loot == null and _trophy != null:
		_trophy.queue_free()
		_trophy = null
	if _trophy != null:
		_trophy.rotation.y = _age * 2.0
		_trophy.visible = escape_left > last_call or fmod(_age, 0.3) < 0.18

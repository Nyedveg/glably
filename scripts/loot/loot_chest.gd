class_name LootChest
extends Interactable
## A wooden chest a boss leaves, holding its loot. Closed it glows and casts the light of the best tier
## inside, like an item on the ground but larger; opened (E) its lid swings up and the items arc out
## around it, each with its own light. The [LootDropper]s of one body put their items into one chest. With friends
## the host opens it; the others only know the best tier inside.

## Opened by someone; a [DungeonRoom] may wake with it.
signal opened

## Seconds the items lie once out, and how far from the chest they land.
@export var item_lifetime: float = 300.0
@export var spill_distance: float = 1.6
## How far the lid swings open, in radians, and how fast. Only looks.
@export var lid_open: float = -1.9
@export var lid_speed: float = 6.0

var items: Array[ItemInstance] = []
var is_open: bool = false

## The best tier inside by rank, as the host tells it, or -1.
var _told_rank: int = -1
var _light: LootLight
var _glow: LootGlow
## The physics frame the chest was made in, so that the droppers of one death share it.
var _made_on: int = -1
var _random: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _lid: Node3D = get_node_or_null("Lid") as Node3D


## The chest that [param body]'s loot goes into this tick: the one its droppers already made, or a new
## one of [param scene] on the ground where it fell.
static func for_body(body: Node3D, scene: PackedScene) -> LootChest:
	var made: LootChest = body.get_meta(&"loot_chest") as LootChest if body.has_meta(&"loot_chest") else null
	if made != null and is_instance_valid(made) and made._made_on == Engine.get_physics_frames():
		return made
	var chest: LootChest = scene.instantiate() as LootChest
	chest._made_on = Engine.get_physics_frames()
	chest._random.seed = hash([Vector3i(body.global_position * 10.0), chest._made_on])
	WorldLink.bring(chest, body.get_parent())
	chest.global_position = DropPoint.find(body, Vector2.ZERO, 0.0)
	chest.rotation.y = body.rotation.y
	body.set_meta(&"loot_chest", chest)
	return chest
## Time since the last pose frame ([PoseClock]).
var _pose_time: float = 0.0


func _ready() -> void:
	super()
	add_to_group(WorldLink.STATE_GROUP)
	prompt = "Open"
	_refresh_glow()


func _process(delta: float) -> void:
	_pose_time += delta
	if PoseClock.advance(delta):
		_animate(_pose_time)
		_pose_time = 0.0


## Swings the lid for the time gone since the last pose frame.
func _animate(delta: float) -> void:
	if _lid != null:
		_lid.rotation.x = lerpf(_lid.rotation.x, lid_open if is_open else 0.0, 1.0 - exp(-lid_speed * delta))


## Fills it from its [LootDropper] children, each rolled as for a kill without luck, and rolls the
## first again until something is in it. For a chest that stands in a dungeon from the start, like the
## haunted church's.
func fill(random: RandomNumberGenerator) -> void:
	_random.seed = random.randi()
	var droppers: Array[Node] = find_children("*", "LootDropper", false, false)
	var rolled: Array[ItemInstance] = []
	for node: Node in droppers:
		rolled.append_array((node as LootDropper).roll(random))
	for i: int in 20:
		if not rolled.is_empty() or droppers.is_empty():
			break
		rolled = (droppers[0] as LootDropper).roll(random)
	add(rolled)


## Puts items into it.
func add(more: Array[ItemInstance]) -> void:
	items.append_array(more)
	if is_inside_tree():
		_refresh_glow()
		WorldLink.tell_state(self)


## The best tier inside, or null when it is empty.
func best_quality() -> ItemQuality:
	var best: ItemQuality = ItemQuality.all()[_told_rank] if _told_rank >= 0 else null
	for item: ItemInstance in items:
		if best == null or item.quality.rank > best.rank:
			best = item.quality
	return best


## Opens it: the items arc out around it and it is no longer used.
func open() -> void:
	if is_open:
		return
	if not NetSession.decides(self):
		WorldLink.ask(self, &"open")
		return
	var angle: float = _random.randf() * TAU
	var top: Vector3 = global_position + Vector3.UP * 0.8
	for item: ItemInstance in items:
		var where: Vector3 = DropPoint.find(self, Vector2.from_angle(angle), spill_distance)
		WorldItem.spawn(get_parent(), item, where, item_lifetime, top)
		angle += TAU * 0.28
	_show_open()
	WorldLink.tell_state(self)
	opened.emit()


func _show_open() -> void:
	is_open = true
	remove_from_group(Interactable.GROUP)
	items.clear()
	_told_rank = -1
	_refresh_glow()


func take_ask(_by: Player, what: StringName, _args: Array) -> void:
	if what == &"open":
		open()


func net_state() -> Array:
	return [is_open, best_quality().rank if best_quality() != null else -1]


func take_net_state(state: Array) -> void:
	if not NetCheck.fits(state, [TYPE_BOOL, TYPE_INT]):
		return
	if state[0] and not is_open:
		_show_open()
	elif not is_open:
		_told_rank = clampi(state[1], -1, ItemQuality.all().size() - 1)
		_refresh_glow()


func _refresh_glow() -> void:
	if _light != null:
		_light.queue_free()
		_light = null
	if _glow != null:
		_glow.queue_free()
		_glow = null
	var best: ItemQuality = best_quality()
	if best == null or is_open:
		return
	_light = LootLight.create(best)
	add_child(_light)
	VisualLayers.mark_item(_light)
	_glow = LootGlow.create(best)
	_glow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_glow)
	_glow.paint(global_position, Vector3.UP, LootGlow.DIAMETER * 2.2, 1.0)

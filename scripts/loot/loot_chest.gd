class_name LootChest
extends Interactable
## A wooden chest a boss leaves, holding its loot. Closed it glows and casts the light of the best tier
## inside, like an item on the ground but larger; opened (E) its lid swings up and the items arc out
## around it, each with its own light. The [LootDropper]s of one body put their items into one chest.

## Seconds the items lie once out, and how far from the chest they land.
@export var item_lifetime: float = 300.0
@export var spill_distance: float = 1.6
## How far the lid swings open, in radians, and how fast. Only looks.
@export var lid_open: float = -1.9
@export var lid_speed: float = 6.0

var items: Array[ItemInstance] = []
var is_open: bool = false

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
	body.get_parent().add_child(chest)
	chest.global_position = DropPoint.find(body, Vector2.ZERO, 0.0)
	chest.rotation.y = body.rotation.y
	body.set_meta(&"loot_chest", chest)
	return chest


func _ready() -> void:
	super()
	prompt = "Open"
	_refresh_glow()


func _process(delta: float) -> void:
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


## The best tier inside, or null when it is empty.
func best_quality() -> ItemQuality:
	var best: ItemQuality = null
	for item: ItemInstance in items:
		if best == null or item.quality.rank > best.rank:
			best = item.quality
	return best


## Opens it: the items arc out around it and it is no longer used.
func open() -> void:
	if is_open:
		return
	is_open = true
	remove_from_group(Interactable.GROUP)
	var angle: float = _random.randf() * TAU
	var top: Vector3 = global_position + Vector3.UP * 0.8
	for item: ItemInstance in items:
		var where: Vector3 = DropPoint.find(self, Vector2.from_angle(angle), spill_distance)
		WorldItem.spawn(get_parent(), item, where, item_lifetime, top)
		angle += TAU * 0.28
	items.clear()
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

class_name WorldItem
extends Node3D
## An item lying on the ground. Found by [Interactor] through its group. With friends the host decides about all of
## them, see [method WorldLink.lay]: whoever asks first gets it.

const GROUP: StringName = &"world_items"
const SHADOW_SIZE: float = 0.7
const SHADOW_OPACITY: float = 0.8
## Shadows of items further away than this are not drawn.
const SHADOW_DISTANCE: float = 30.0
## Blinks for this many seconds before it vanishes.
const BLINK_TIME: float = 20.0
const BLINK_PERIOD: float = 0.5
## Seconds a dropped item's model flies from whoever dropped it to where it lies, and how high it
## arcs. Only looks: the item lies there from the start.
const FLIGHT_TIME: float = 0.45
const ARC_HEIGHT: float = 0.9

## Item to create for pickups placed in a map.
@export var data: ItemData
## Its tier. Empty for the lowest.
@export var quality: ItemQuality
@export var float_height: float = 0.55
@export var spin_speed: float = 1.2

var item: ItemInstance
## Seconds until it vanishes. 0 for never.
var time_left: float = 0.0
## Its number in a game with friends, the same on every machine. 0 alone.
var told_id: int = 0

var _display: Node3D
var _light: LootLight
var _age: float = 0.0
var _flight_left: float = 0.0
## From where it lies to where it was dropped, while its model flies.
var _flown: Vector3 = Vector3.ZERO


## Puts an existing item on the ground, for everyone. With a [param lifetime] it vanishes after that long. Dropped
## by someone, its model pops out of [param from] and arcs to where it lies. In a friend's game the host is asked to
## do it, and this returns null. What would land in the sea comes ashore ([method Water.ashore]).
static func spawn(parent: Node, instance: ItemInstance, where: Vector3, lifetime: float = 0.0, from: Vector3 = Vector3.INF) -> WorldItem:
	where = Water.ashore(parent, where)
	if NetSession.is_guest():
		WorldLink.ask(null, &"lay", [CharacterSave.item_dict(instance), where, lifetime, from if from.is_finite() else where])
		return null
	var world_item: WorldItem = put(parent, instance, where, lifetime, from)
	if WorldLink.current() != null:
		WorldLink.current().lay(world_item)
	return world_item


## The same only on this machine.
static func put(parent: Node, instance: ItemInstance, where: Vector3, lifetime: float = 0.0, from: Vector3 = Vector3.INF) -> WorldItem:
	var world_item: WorldItem = WorldItem.new()
	world_item.data = instance.data
	world_item.item = instance
	world_item.time_left = lifetime
	if from.is_finite():
		world_item._flown = from - where
		world_item._flight_left = FLIGHT_TIME
	parent.add_child(world_item)
	world_item.global_position = where
	world_item.reset_physics_interpolation()
	return world_item


func _ready() -> void:
	add_to_group(GROUP)
	if item == null:
		_create_item()
	_add_shadow()
	_display = Node3D.new()
	_display.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_display)
	var model: Node3D = item.create_model()
	if model != null:
		model.rotation_degrees = data.icon_rotation
		_display.add_child(model)
		VisualLayers.mark_item(model)
		# A hard light rim (the toon shader's highlight), so it stands out to be picked up.
		for node: Node in [model as Node] + model.find_children("*", "GeometryInstance3D", true, false):
			if node is GeometryInstance3D:
				(node as GeometryInstance3D).set_instance_shader_parameter(&"highlight", 1.0)
	_light = LootLight.create(item.quality)
	add_child(_light)
	VisualLayers.mark_item(_light)


## Takes it off the ground, once: null if someone else was faster.
func take() -> ItemInstance:
	if not is_in_group(GROUP):
		return null
	# Gone at once, so it cannot be taken twice before it is freed.
	remove_from_group(GROUP)
	queue_free()
	return item


## Where its model comes flying from now, or where it lies.
func flies_from() -> Vector3:
	return global_position + (_flown if _flight_left > 0.0 else Vector3.ZERO)


func _physics_process(delta: float) -> void:
	if time_left <= 0.0:
		return
	time_left -= delta
	if time_left <= 0.0 and NetSession.decides(self):
		take()
	elif time_left <= 0.0:
		# The host says when it is gone.
		time_left = 0.01


func _process(delta: float) -> void:
	_age += delta
	var flying: Vector3 = Vector3.ZERO
	if _flight_left > 0.0:
		_flight_left = maxf(_flight_left - delta, 0.0)
		var done: float = 1.0 - _flight_left / FLIGHT_TIME
		flying = _flown * (1.0 - done) + Vector3.UP * ARC_HEIGHT * 4.0 * done * (1.0 - done)
	_light.visible = _flight_left <= 0.0
	_display.transform = Transform3D(Basis(Vector3.UP, _age * spin_speed), Vector3(0.0, float_height + sin(_age * 2.0) * 0.06, 0.0) + flying)
	if time_left > 0.0 and time_left <= BLINK_TIME:
		visible = is_shown()


## Returns false during the dark half of the blinking shortly before it vanishes.
func is_shown() -> bool:
	if time_left <= 0.0 or time_left > BLINK_TIME:
		return true
	return fmod(time_left, BLINK_PERIOD) < BLINK_PERIOD * 0.5


## The same place in a map always gets the same skin.
func _create_item() -> void:
	item = ItemInstance.create(data, quality)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash(Vector3i(position * 10.0))
	item.roll_skin(random)


func _add_shadow() -> void:
	_add_decal(ShadowDecal.new(), SHADOW_SIZE, SHADOW_OPACITY)
	_add_decal(LootGlow.create(item.quality), LootGlow.DIAMETER, 1.0)


func _add_decal(decal: ShadowDecal, diameter: float, opacity: float) -> void:
	decal.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	decal.distance_fade_enabled = true
	decal.distance_fade_begin = SHADOW_DISTANCE
	decal.distance_fade_length = 5.0
	add_child(decal)
	decal.paint(global_position, Vector3.UP, diameter, opacity)

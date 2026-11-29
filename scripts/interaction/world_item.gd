class_name WorldItem
extends Node3D
## An item lying on the ground. Found by [Interactor] through its group.

const GROUP: StringName = &"world_items"
const SHADOW_SIZE: float = 0.7
const SHADOW_OPACITY: float = 0.8
## Shadows of items further away than this are not drawn.
const SHADOW_DISTANCE: float = 30.0
## Blinks for this many seconds before it vanishes.
const BLINK_TIME: float = 20.0
const BLINK_PERIOD: float = 0.5

## Item to create for pickups placed in a map.
@export var data: ItemData
## Its tier. Empty for the lowest.
@export var quality: ItemQuality
@export var float_height: float = 0.55
@export var spin_speed: float = 1.2

var item: ItemInstance
## Seconds until it vanishes. 0 for never.
var time_left: float = 0.0

var _display: Node3D
var _age: float = 0.0


## Puts an existing item on the ground. With a [param lifetime] it vanishes after that long.
static func spawn(parent: Node, instance: ItemInstance, where: Vector3, lifetime: float = 0.0) -> WorldItem:
	var world_item: WorldItem = WorldItem.new()
	world_item.data = instance.data
	world_item.item = instance
	world_item.time_left = lifetime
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
	var light: LootLight = LootLight.create(item.quality)
	add_child(light)
	VisualLayers.mark_item(light)


func _physics_process(delta: float) -> void:
	if time_left > 0.0:
		time_left -= delta
		if time_left <= 0.0:
			remove_from_group(GROUP)
			queue_free()


func _process(delta: float) -> void:
	_age += delta
	_display.transform = Transform3D(Basis(Vector3.UP, _age * spin_speed), Vector3(0.0, float_height + sin(_age * 2.0) * 0.06, 0.0))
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

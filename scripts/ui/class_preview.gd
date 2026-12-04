class_name ClassPreview
extends SubViewport
## Slowly turning model of a character in its full look, as in the game: the body of its class at the
## size its Might gives, a complete set's body, the hat, accessories in the body, and hands (gloves if
## worn) with what they hold. For the class selection, the character slots and the estate's pedestals.

## Loaded on first use: its script refers back to this one through [Stats].
const CONFIG: String = "res://resources/attribute_config.tres"

@export var background: Color = Color(0.20, 0.18, 0.33)
@export var turn_speed: float = 35.0

var _root: Node3D = Node3D.new()


## Builds the preview of a new character of a class, with its starting items.
func show_class(character_class: CharacterClass) -> void:
	var worn: Dictionary[Equipment.Slot, ItemInstance] = {}
	for starting: StartingItem in character_class.starting_items:
		if not starting.in_bag:
			worn[starting.slot] = ItemInstance.create(starting.item)
	_show(build_model(character_class, worn), 1.0)


## Builds the preview of a saved character, skins included.
func show_character(save: CharacterSave) -> void:
	var body_size: float = size_of(save)
	_show(build_model(save.character_class, save.worn, body_size), body_size)


func _process(delta: float) -> void:
	_root.rotation.y += deg_to_rad(turn_speed) * delta


## How large a saved character is in the game: Might from class, level, oozes and gear, and the size
## its gear gives. Buffs are not saved, so none count.
static func size_of(save: CharacterSave) -> float:
	var gear: Inventory = Inventory.new()
	gear.equipment.restore(save.worn)
	var bonuses: StatBonuses = gear.total_bonuses()
	gear.free()
	var worn_might: float = bonuses.attributes.might if bonuses.attributes != null else 0.0
	var config: AttributeConfig = load(CONFIG) as AttributeConfig
	var might: float = save.character_class.max_attributes.might * config.growth(save.level) + save.oozes.might + worn_might
	return maxf(config.base_size + config.size_of(might) + bonuses.size, 0.1)


## A model of a character of a class wearing [param worn], facing +Z, standing on its origin, as
## large as [param body_size]. Placed like [EquipmentVisual] places them on a body at rest.
static func build_model(character_class: CharacterClass, worn: Dictionary[Equipment.Slot, ItemInstance], body_size: float = 1.0) -> Node3D:
	var model: Node3D = Node3D.new()
	var body: Node3D = character_class.body.instantiate() as Node3D
	model.add_child(body)
	var body_mesh: MeshInstance3D = body.get_node("Body") as MeshInstance3D
	var complete: ItemSet = _complete_set(worn)
	if complete != null and complete.appearance != null and complete.appearance.body_material != null:
		body_mesh.material_override = BlobVisual.fitted_material(complete.appearance.body_material, body_mesh)
	var hat: ItemInstance = worn.get(Equipment.Slot.HAT)
	if hat != null:
		var hat_model: Node3D = hat.create_model()
		hat_model.position = Vector3.UP * character_class.hat_height
		model.add_child(hat_model)
	for i: int in character_class.accessory_points.size():
		var slot: Equipment.Slot = (Equipment.Slot.ACCESSORY_1 + i) as Equipment.Slot
		var accessory: ItemInstance = worn.get(slot)
		if accessory != null:
			var accessory_model: Node3D = accessory.create_model()
			accessory_model.transform = Transform3D(Basis(Vector3.UP, slot * 2.0) * character_class.accessory_scale, character_class.accessory_points[i])
			model.add_child(accessory_model)
	var gloves: ItemInstance = worn.get(Equipment.Slot.HANDS)
	for slot: Equipment.Slot in [Equipment.Slot.WEAPON_RIGHT, Equipment.Slot.WEAPON_LEFT]:
		var item: ItemInstance = worn.get(slot)
		var held: Node3D = item.create_model() if item != null and item.data.model != null else null
		add_hand(model, body_mesh, item.data if item != null else null, held, slot == Equipment.Slot.WEAPON_LEFT, gloves)
	model.scale = Vector3.ONE * body_size
	return model


## A hand like in the game, with the item in it, if any: a copy of the body, or the worn gloves. +Z is
## forward here, so right is -X.
static func add_hand(model: Node3D, body_mesh: MeshInstance3D, item: ItemData, item_model: Node3D, is_left: bool, gloves: ItemInstance = null) -> void:
	var weapon: WeaponData = item as WeaponData
	var is_shield: bool = weapon != null and weapon.style == WeaponData.Style.SHIELD
	var hand: Node3D = Node3D.new()
	hand.position = Vector3(0.75 if is_left else -0.75, 0.5, 0.2)
	# Hands look along their -Z, here forward, as in the game. Weapons are held up, shields face forward.
	hand.rotation_degrees = Vector3(55.0 if item_model != null and not is_shield else 0.0, 180.0, 0.0)
	model.add_child(hand)
	if gloves != null:
		var glove: Node3D = gloves.create_model()
		# Models are made for the right hand, as [FloatingHand] mirrors them.
		glove.scale = Vector3(-1.0 if is_left else 1.0, 1.0, 1.0)
		hand.add_child(glove)
	else:
		var ball: MeshInstance3D = MeshInstance3D.new()
		ball.mesh = body_mesh.mesh
		ball.material_override = body_mesh.material_override
		ball.basis = body_mesh.basis.scaled(Vector3.ONE * 0.3)
		hand.add_child(ball)
	if item_model != null:
		hand.add_child(item_model)


## The first set whose every piece is worn, as [method Inventory.complete_set] finds it.
static func _complete_set(worn: Dictionary[Equipment.Slot, ItemInstance]) -> ItemSet:
	var gear: Inventory = Inventory.new()
	gear.equipment.restore(worn)
	var complete: ItemSet = gear.complete_set()
	gear.free()
	return complete


## Frames the model: a larger one is seen from further away.
func _show(model: Node3D, body_size: float) -> void:
	own_world_3d = true
	add_child(_root)
	_root.add_child(model)
	_add_camera(maxf(body_size, 1.0))


func _add_camera(body_size: float) -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = background
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.75, 0.95)
	environment.ambient_light_energy = 0.6
	var camera: Camera3D = Camera3D.new()
	camera.environment = environment
	camera.fov = 38.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 1.2, 3.5) * body_size, Vector3(0.0, 0.7, 0.0) * body_size)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45.0, 30.0, 0.0)
	add_child(light)

class_name MuzzleFlash
extends MeshInstance3D
## Only looks: a short stippled flash at the barrel of a gun that fires, or a larger burst at a staff's
## hand in the colours of its shot. It sits in the held model, so it moves and grows with it, and frees
## itself.

const DURATION: float = 0.07
## Size in the model: wide, and longer along the barrel.
const SIZE: Vector3 = Vector3(0.13, 0.13, 0.28)
## Where the barrel ends in a model without a node named "Muzzle".
const FRONT: Vector3 = Vector3(0.0, 0.0, -0.4)

var _age: float = 0.0
var _material: ShaderMaterial = ShaderMaterial.new()
## How much larger and longer than a gun's.
var _grow: float = 1.0


## Shows a flash just in front of the "Muzzle" node of [param model], a weapon held by [param player], in
## [param colors] (hot, warm, dark; empty for fire), [param grow] times as large and long as a gun's.
static func spawn(model: Node3D, player: Player, colors: PackedColorArray = PackedColorArray(), grow: float = 1.0) -> MuzzleFlash:
	var flash: MuzzleFlash = MuzzleFlash.new()
	flash._grow = grow
	Explosion.tint(flash._material, colors)
	var muzzle: Node3D = model.get_node_or_null("Muzzle") as Node3D
	model.add_child(flash)
	# Models point along -Z.
	flash.position = (muzzle.position if muzzle != null else FRONT) + Vector3.FORWARD * SIZE.z * grow * 0.5
	VisualLayers.mark_character(flash, player)
	return flash


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 8
	sphere.rings = 4
	mesh = sphere
	_material.shader = Explosion.SHADER
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_update()


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION * _grow:
		queue_free()
		return
	_update()


func _update() -> void:
	var progress: float = _age / (DURATION * _grow)
	scale = SIZE * _grow * lerpf(1.0, 0.4, progress)
	_material.set_shader_parameter(&"progress", progress * 0.7)

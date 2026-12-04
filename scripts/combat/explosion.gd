class_name Explosion
extends MeshInstance3D
## Only looks and sound: a stippled fireball that grows and burns out, and a bang. Other colours make
## it frost or anything else.

const SHADER: Shader = preload("res://shaders/explosion.gdshader")
const DURATION: float = 0.4

static var _sound: ChipSound

var _age: float = 0.0
var _radius: float = 1.0
var _material: ShaderMaterial = ShaderMaterial.new()


## The bang, loaded when it is first needed. As a constant it was loaded in the middle of the scripts that
## know each other, and then came without its own script.
static func sound() -> ChipSound:
	if _sound == null:
		_sound = load("res://resources/sounds/explosion.tres") as ChipSound
	return _sound


## Shows an explosion, in [param colors] (hot, warm, dark) or else as fire.
static func spawn(parent: Node, point: Vector3, radius: float, colors: PackedColorArray = PackedColorArray()) -> void:
	var explosion: Explosion = Explosion.new()
	explosion._radius = radius
	tint(explosion._material, colors)
	parent.add_child(explosion)
	explosion.global_position = point
	# Beside it, because it is gone before the sound is.
	sound().play_at(parent, point)


## Gives a material of the explosion shader three colours (hot, warm, dark), if there are three.
static func tint(material: ShaderMaterial, colors: PackedColorArray) -> void:
	if colors.size() < 3:
		return
	material.set_shader_parameter(&"hot_color", colors[0])
	material.set_shader_parameter(&"warm_color", colors[1])
	material.set_shader_parameter(&"smoke_color", colors[2])


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 14
	sphere.rings = 7
	mesh = sphere
	_material.shader = SHADER
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_update()


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
		return
	_update()


func _update() -> void:
	var progress: float = _age / DURATION
	scale = Vector3.ONE * _radius * lerpf(0.3, 1.0, 1.0 - pow(1.0 - progress, 3.0))
	_material.set_shader_parameter(&"progress", progress)

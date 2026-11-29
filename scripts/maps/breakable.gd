class_name Breakable
extends StaticBody3D
## Something that breaks when hit enough, like a pot: it bursts into pieces, its [LootDropper] drops
## what it holds, and after a while it stands there again. Solid and hittable while whole. Helpers and
## turrets leave it alone; only those who mean to break it do.

const DUST_SHADER: Shader = preload("res://shaders/dust.gdshader")

## Seconds until it stands there again. 0 for never.
@export var respawn_time: float = 20.0
## Colour of the pieces it bursts into.
@export var piece_color: Color = Color(0.76, 0.42, 0.28)
@export var piece_count: int = 14

var _layers: int = 0
var _back_left: float = 0.0

@onready var _stats: Stats = $Stats
@onready var _model: Node3D = $Model


func _ready() -> void:
	_layers = collision_layer
	_stats.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if _back_left <= 0.0:
		return
	_back_left -= delta
	if _back_left <= 0.0:
		_stats.reset()
		collision_layer = _layers
		_model.visible = true


## Returns true while it lies in pieces.
func is_broken() -> bool:
	return _stats.is_dead()


func _on_died() -> void:
	collision_layer = 0
	_model.visible = false
	_back_left = respawn_time
	_burst()


## Only looks: pieces fly off and fall.
func _burst() -> void:
	var piece: BoxMesh = BoxMesh.new()
	piece.size = Vector3(0.09, 0.05, 0.07)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = DUST_SHADER
	material.set_shader_parameter(&"dust_color", piece_color)
	piece.material = material
	var pieces: CPUParticles3D = CPUParticles3D.new()
	pieces.mesh = piece
	pieces.amount = piece_count
	pieces.lifetime = 0.9
	pieces.one_shot = true
	pieces.explosiveness = 1.0
	pieces.direction = Vector3.UP
	pieces.spread = 70.0
	pieces.initial_velocity_min = 2.0
	pieces.initial_velocity_max = 4.5
	pieces.angular_velocity_min = -360.0
	pieces.angular_velocity_max = 360.0
	pieces.gravity = Vector3(0.0, -12.0, 0.0)
	pieces.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	pieces.emission_sphere_radius = 0.25
	pieces.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# In its own place under the pot, which never moves, and only started once it is there.
	pieces.local_coords = true
	pieces.emitting = false
	pieces.position = Vector3.UP * 0.35
	pieces.finished.connect(pieces.queue_free)
	add_child(pieces)
	pieces.restart()

class_name FlameWall
extends StaticBody3D
## A wall of green fire across a doorway that bodies cannot pass while it burns. It stands on the bounds
## layer, so shots and the camera go through and nobody wall-jumps off it (see [WallSensor]). A
## [DungeonRoom] lights it when it wakes and puts it out once cleared. It spans its local X.

const HAZE: Material = preload("res://resources/materials/haze.tres")

@export var width: float = 4.6
@export var height: float = 40.0
## How high the fire looks.
@export var flame_height: float = 3.2

var is_lit: bool = false

var _shape: CollisionShape3D
var _looks: Node3D


func _ready() -> void:
	collision_layer = HitQuery.BOUNDS_MASK
	collision_mask = 0
	_shape = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(width, height, 0.6)
	_shape.shape = box
	_shape.position = Vector3.UP * height * 0.5
	_shape.disabled = true
	add_child(_shape)
	_looks = Node3D.new()
	add_child(_looks)
	var curtain: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(width, flame_height)
	quad.material = HAZE
	curtain.mesh = quad
	curtain.position = Vector3.UP * flame_height * 0.5
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_looks.add_child(curtain)
	var flames: SoulFlames = SoulFlames.new()
	flames.area = Vector3(width, 0.4, 0.4)
	flames.size = 0.14
	flames.position = Vector3.UP * 0.3
	_looks.add_child(flames)
	# More and taller than a skeleton's, once SoulFlames has set itself up.
	flames.amount = 90
	flames.lifetime = 1.1
	flames.initial_velocity_min = 1.2
	flames.initial_velocity_max = 2.6
	var glow: FireLight = FireLight.new()
	glow.light_color = Color(0.35, 1.0, 0.45)
	glow.light_energy = 1.6
	glow.omni_range = 7.0
	glow.position = Vector3.UP * 1.5
	_looks.add_child(glow)
	_show(false)


## Bars the doorway.
func light() -> void:
	is_lit = true
	_shape.disabled = false
	_show(true)


## Opens it again.
func put_out() -> void:
	is_lit = false
	_shape.disabled = true
	_show(false)


## Only looks; out, its fire stops working too.
func _show(burning: bool) -> void:
	_looks.visible = burning
	_looks.process_mode = Node.PROCESS_MODE_INHERIT if burning else Node.PROCESS_MODE_DISABLED

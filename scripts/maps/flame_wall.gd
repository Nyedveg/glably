class_name FlameWall
extends StaticBody3D
## A wall of green fire across a doorway while its room fights: players inside cannot leave, but players
## outside walk in, so a friend who comes late is never shut out. It stands on the bounds layer, so shots
## and the camera go through and nobody wall-jumps off it (see [WallSensor]). A [DungeonRoom] lights it
## when it wakes and puts it out once cleared. It spans its local X.

const HAZE: Material = preload("res://resources/materials/haze.tres")

@export var width: float = 4.6
@export var height: float = 40.0
## How high the fire looks.
@export var flame_height: float = 3.2
## A player in the room this far from the wall is held by it, whichever side they came in by.
@export var held_past: float = 0.8

## The room it bars (its parent). Only players outside of it pass.
var room: DungeonRoom

var is_lit: bool = false
## Players who may pass now (they are outside, or just came in).
var _passing: Array[PhysicsBody3D] = []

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
	for body: PhysicsBody3D in _passing:
		if is_instance_valid(body):
			body.remove_collision_exception_with(self)
	_passing.clear()


## While it burns: players outside pass through, players inside are held once they are clear of it.
func _physics_process(_delta: float) -> void:
	if not is_lit:
		return
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var body: PhysicsBody3D = node as PhysicsBody3D
		var is_inside: bool = room.is_inside(body.global_position)
		if not is_inside and not body in _passing:
			body.add_collision_exception_with(self)
			_passing.append(body)
		elif is_inside and body in _passing and not _is_near(body.global_position):
			body.remove_collision_exception_with(self)
			_passing.erase(body)


## Returns true for a point in the doorway it spans.
func _is_near(point: Vector3) -> bool:
	var local: Vector3 = to_local(point)
	return absf(local.z) <= held_past and absf(local.x) <= width * 0.5 + held_past


## Only looks; out, its fire stops working too.
func _show(burning: bool) -> void:
	_looks.visible = burning
	_looks.process_mode = Node.PROCESS_MODE_INHERIT if burning else Node.PROCESS_MODE_DISABLED

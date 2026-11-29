@tool
class_name BlockoutRamp
extends StaticBody3D
## Solid wedge with an exact angle for test maps.
##
## The origin is the middle of the low edge. The ramp rises toward -Z.

@export_range(1.0, 89.0, 0.5) var angle: float = 25.0:
	set(value):
		angle = value
		_rebuild()
@export var height: float = 5.0:
	set(value):
		height = maxf(value, 0.01)
		_rebuild()
@export var width: float = 5.0:
	set(value):
		width = maxf(value, 0.01)
		_rebuild()
@export var material: Material:
	set(value):
		material = value
		_rebuild()

var _mesh_instance: MeshInstance3D
var _collider: CollisionShape3D


func _ready() -> void:
	_mesh_instance = MeshInstance3D.new()
	_collider = CollisionShape3D.new()
	# Internal children are generated, so they are not saved into the scene.
	add_child(_mesh_instance, false, Node.INTERNAL_MODE_BACK)
	add_child(_collider, false, Node.INTERNAL_MODE_BACK)
	_rebuild()


## Horizontal length of the ramp.
func run_length() -> float:
	return height / tan(deg_to_rad(angle))


func _rebuild() -> void:
	if _collider == null:
		return
	var half: float = width * 0.5
	var run: float = run_length()
	var low_left: Vector3 = Vector3(-half, 0.0, 0.0)
	var low_right: Vector3 = Vector3(half, 0.0, 0.0)
	var back_left: Vector3 = Vector3(-half, 0.0, -run)
	var back_right: Vector3 = Vector3(half, 0.0, -run)
	var top_left: Vector3 = Vector3(-half, height, -run)
	var top_right: Vector3 = Vector3(half, height, -run)

	var builder: BlockoutMesh = BlockoutMesh.new()
	builder.add_quad(Vector3(0.0, run, height).normalized(), low_left, low_right, top_right, top_left)
	builder.add_quad(Vector3.FORWARD, back_left, back_right, top_right, top_left)
	builder.add_quad(Vector3.DOWN, low_left, low_right, back_right, back_left)
	builder.add_quad(Vector3.LEFT, low_left, back_left, top_left, low_left)
	builder.add_quad(Vector3.RIGHT, low_right, back_right, top_right, low_right)
	_mesh_instance.mesh = builder.commit(material)

	var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array([low_left, low_right, back_left, back_right, top_left, top_right])
	_collider.shape = shape

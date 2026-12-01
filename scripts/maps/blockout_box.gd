@tool
class_name BlockoutBox
extends StaticBody3D
## Solid box for test maps. The origin is the centre of its bottom face.

@export var size: Vector3 = Vector3(2.0, 2.0, 2.0):
	set(value):
		size = value.max(Vector3.ONE * 0.01)
		_rebuild()
@export var material: Material:
	set(value):
		material = value
		_rebuild()
## How many surfaces it lies on, like a floor on the ground. See the toon shader's depth_layer.
@export var lies_on: int = 0:
	set(value):
		lies_on = value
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


func _rebuild() -> void:
	if _collider == null:
		return
	_mesh_instance.mesh = _build_mesh()
	_mesh_instance.set_instance_shader_parameter(&"depth_layer", float(lies_on))
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	_collider.shape = shape
	_collider.position = Vector3(0.0, size.y * 0.5, 0.0)


func _build_mesh() -> ArrayMesh:
	var x: float = size.x * 0.5
	var y: float = size.y
	var z: float = size.z * 0.5
	var builder: BlockoutMesh = BlockoutMesh.new()
	builder.add_quad(Vector3.UP, Vector3(-x, y, -z), Vector3(x, y, -z), Vector3(x, y, z), Vector3(-x, y, z))
	builder.add_quad(Vector3.DOWN, Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z))
	builder.add_quad(Vector3.BACK, Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(x, y, z), Vector3(-x, y, z))
	builder.add_quad(Vector3.FORWARD, Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, y, -z), Vector3(-x, y, -z))
	builder.add_quad(Vector3.RIGHT, Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(x, y, z), Vector3(x, y, -z))
	builder.add_quad(Vector3.LEFT, Vector3(-x, 0, -z), Vector3(-x, 0, z), Vector3(-x, y, z), Vector3(-x, y, -z))
	return builder.commit(material)

@tool
class_name BlockoutPatch
extends MeshInstance3D
## Flat coloured area on top of a [BlockoutBox] floor. Visual only.
##
## Keep edges on multiples of [constant BlockoutMesh.CELL] in world space. Then its vertices
## lie exactly above those of the floor and snap the same way; [member lies_on] keeps it in front.

@export var size: Vector2 = Vector2(4.0, 4.0):
	set(value):
		size = value.max(Vector2.ONE * 0.01)
		_rebuild()
@export var material: Material:
	set(value):
		material = value
		_rebuild()
## How many surfaces it lies on, like a patch of grass on paving on the ground. See the toon
## shader's depth_layer.
@export var lies_on: int = 1:
	set(value):
		lies_on = value
		set_instance_shader_parameter(&"depth_layer", float(lies_on))


func _ready() -> void:
	add_to_group(ExploredMap.PATCH_GROUP)
	set_instance_shader_parameter(&"depth_layer", float(lies_on))
	_rebuild()


## Area on the world XZ plane.
func area() -> Rect2:
	return Rect2(global_position.x - size.x * 0.5, global_position.z - size.y * 0.5, size.x, size.y)


## Returns true if a point lies on this area. Patches are never turned.
func covers(point: Vector3) -> bool:
	var offset: Vector3 = point - global_position
	return absf(offset.x) <= size.x * 0.5 and absf(offset.z) <= size.y * 0.5 and absf(offset.y) < 0.2


func _rebuild() -> void:
	if not is_node_ready():
		return
	var x: float = size.x * 0.5
	var z: float = size.y * 0.5
	var builder: BlockoutMesh = BlockoutMesh.new(false)
	builder.add_quad(Vector3.UP, Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z))
	mesh = builder.commit(material)

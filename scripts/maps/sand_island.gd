@tool
class_name SandIsland
extends StaticBody3D
## Land rising out of the sea, for the Undying Beach: a flat top of the shape [member outline] (x, z
## round this node) at this node's height, and sides that slope outwards [member run] metres for every
## metre down to [member depth] below the top, under the [Water]. Also smaller ones on top of it (grass,
## terraces) and the sandbar between islands. Its mesh and collider are built from the same faces.

@export var outline: PackedVector2Array = PackedVector2Array([Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)]):
	set(value):
		outline = value
		_rebuild()
@export var depth: float = 2.4:
	set(value):
		depth = maxf(value, 0.05)
		_rebuild()
@export var run: float = 2.0:
	set(value):
		run = maxf(value, 0.0)
		_rebuild()
@export var material: Material:
	set(value):
		material = value
		_rebuild()
## How many surfaces it lies on, see the toon shader's depth_layer.
@export var lies_on: int = 0:
	set(value):
		lies_on = value
		_rebuild()

## A corner's side moves out at most this many times as far as a straight side's, so sharp corners do
## not grow spikes.
const MITER_LIMIT: float = 2.0

var _mesh_instance: MeshInstance3D
var _collider: CollisionShape3D


func _ready() -> void:
	_mesh_instance = MeshInstance3D.new()
	_collider = CollisionShape3D.new()
	# Internal children are generated, so they are not saved into the scene.
	add_child(_mesh_instance, false, Node.INTERNAL_MODE_BACK)
	add_child(_collider, false, Node.INTERNAL_MODE_BACK)
	_rebuild()


## Returns true if [param at] (x, z in its own space) lies on its flat top.
func has_point(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(at, outline)


func _rebuild() -> void:
	if _collider == null or outline.size() < 3:
		return
	var mesh: ArrayMesh = _build_mesh()
	_mesh_instance.mesh = mesh
	_mesh_instance.set_instance_shader_parameter(&"depth_layer", float(lies_on))
	_collider.shape = mesh.create_trimesh_shape()


func _build_mesh() -> ArrayMesh:
	var points: PackedVector2Array = outline.duplicate()
	if Geometry2D.is_polygon_clockwise(points):
		points.reverse()
	var builder: BlockoutMesh = BlockoutMesh.new(false)
	_add_top(builder, points)
	var count: int = points.size()
	var outer: PackedVector2Array = []
	for i: int in count:
		outer.append(points[i] + _outwards(points, i) * run * depth)
	for i: int in count:
		var next: int = (i + 1) % count
		var along: Vector2 = (points[next] - points[i]).normalized()
		var out: Vector2 = Vector2(along.y, -along.x)
		var normal: Vector3 = Vector3(out.x, run, out.y).normalized()
		builder.add_quad(normal, Vector3(points[i].x, 0.0, points[i].y), Vector3(points[next].x, 0.0, points[next].y),
			Vector3(outer[next].x, -depth, outer[next].y), Vector3(outer[i].x, -depth, outer[i].y))
	return builder.commit(material)


## The top in cells of the mesh builder's size, so no triangle is large enough to warp.
func _add_top(builder: BlockoutMesh, points: PackedVector2Array) -> void:
	var whole: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		whole = whole.expand(point)
	var cell: float = BlockoutMesh.CELL
	var start: Vector2 = (whole.position / cell).floor() * cell
	var y: float = start.y
	while y < whole.end.y:
		var x: float = start.x
		while x < whole.end.x:
			var square: PackedVector2Array = [Vector2(x, y), Vector2(x + cell, y), Vector2(x + cell, y + cell), Vector2(x, y + cell)]
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(square, points):
				var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(piece)
				for t: int in range(0, triangles.size(), 3):
					var a: Vector2 = piece[triangles[t]]
					var b: Vector2 = piece[triangles[t + 1]]
					var c: Vector2 = piece[triangles[t + 2]]
					builder.add_triangle(Vector3.UP, Vector3(a.x, 0.0, a.y), Vector3(b.x, 0.0, b.y), Vector3(c.x, 0.0, c.y))
			x += cell
		y += cell


## The way a corner moves out as the sides go down: between the two sides' ways out.
func _outwards(points: PackedVector2Array, i: int) -> Vector2:
	var count: int = points.size()
	var before: Vector2 = (points[i] - points[(i - 1 + count) % count]).normalized()
	var after: Vector2 = (points[(i + 1) % count] - points[i]).normalized()
	var out_before: Vector2 = Vector2(before.y, -before.x)
	var out_after: Vector2 = Vector2(after.y, -after.x)
	var middle: Vector2 = (out_before + out_after).normalized()
	var cosine: float = maxf(middle.dot(out_after), 1.0 / MITER_LIMIT)
	return middle / cosine

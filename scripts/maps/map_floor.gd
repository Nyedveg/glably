class_name MapFloor
extends Node3D
## One storey for the map: the inside of a building, the space under a bridge. Standing inside this
## box, the map shows what is in it instead of the topmost surface. The origin is the centre of its
## bottom face; the box is never turned.

const GROUP: StringName = &"map_floors"

## Width (x), height (y) and depth (z). The top should be just below the ceiling.
@export var size: Vector3 = Vector3(8.0, 3.0, 8.0)


func _enter_tree() -> void:
	add_to_group(GROUP)


## Returns true if a point, e.g. the feet of a player, is inside.
func contains(point: Vector3) -> bool:
	var offset: Vector3 = point - global_position
	return absf(offset.x) <= size.x * 0.5 and absf(offset.z) <= size.z * 0.5 and offset.y >= -0.3 and offset.y <= size.y


## Area on the world XZ plane.
func rect() -> Rect2:
	return Rect2(global_position.x - size.x * 0.5, global_position.z - size.z * 0.5, size.x, size.z)


## Height the rays of the map start at.
func top() -> float:
	return global_position.y + size.y


## Height they end at, a little below the floor.
func bottom() -> float:
	return global_position.y - 1.0


## Returns the smallest floor that contains a point, or null.
static func find_at(tree: SceneTree, point: Vector3) -> MapFloor:
	var best: MapFloor = null
	for node: Node in tree.get_nodes_in_group(GROUP):
		var each: MapFloor = node as MapFloor
		if each.contains(point) and (best == null or each.size.x * each.size.z < best.size.x * best.size.z):
			best = each
	return best

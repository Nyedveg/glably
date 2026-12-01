@tool
class_name DeadForest
extends Node3D
## A dead forest around a square clearing: crooked bare trees, stumps, fallen logs and stones, scattered
## from a seed between [member clearing] and [member edge] (half sides of squares around this node), or
## in [member outer] around the rectangles of [member clear], like the rooms of a dungeon.
## Trunks, stumps, logs and stones are solid (layer 1); branches and twigs are only looks. Everything is
## drawn as a few [MultiMeshInstance3D]s. Built in [method _ready], also in the editor (reopen the scene to
## see changed exports).

@export var layout_seed: int = 7
## Half the side of the empty square in the middle, and of the square the forest fills.
@export var clearing: float = 27.0
@export var edge: float = 70.0
## Optional, in place of the squares: rectangles (x, z) kept clear, and the rectangle filled.
@export var clear: Array[Rect2] = []
@export var outer: Rect2 = Rect2()
@export var trees: int = 380
@export var stumps: int = 60
@export var logs: int = 35
@export var stones: int = 80
## No two trees stand closer than this.
@export var spacing: float = 2.6
@export var tree_height: Vector2 = Vector2(4.0, 8.5)
@export var trunk_width: Vector2 = Vector2(0.25, 0.55)
@export var trunk_material: Material = preload("res://resources/materials/trunk.tres")
@export var stone_material: Material = preload("res://resources/materials/rock.tres")
## The forest is drawn in squares this wide, each only within [member draw_distance] of the camera:
## one mesh for all of it could never be left out, even far behind the fog.
@export var tile: float = 24.0
@export var draw_distance: float = 90.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _wood: Array[Transform3D] = []
var _stones: Array[Transform3D] = []
var _body: StaticBody3D
var _clear: Array[Rect2] = []
var _outer: Rect2 = Rect2()
## Trees and stumps by cells of [member spacing], to keep them apart quickly.
var _grid: Dictionary[Vector2i, PackedVector3Array] = {}


func _ready() -> void:
	_rng.seed = layout_seed
	_clear = clear if not clear.is_empty() else ([Rect2(-clearing, -clearing, clearing * 2.0, clearing * 2.0)] as Array[Rect2])
	_outer = outer if outer.has_area() else Rect2(-edge, -edge, edge * 2.0, edge * 2.0)
	_body = StaticBody3D.new()
	add_child(_body, false, Node.INTERNAL_MODE_BACK)
	for _i: int in trees:
		var spot: Vector3 = _free_spot(true)
		if spot != Vector3.INF:
			_add_tree(spot)
	for _i: int in stumps:
		var spot: Vector3 = _free_spot(true)
		if spot != Vector3.INF:
			var width: float = _rng.randf_range(trunk_width.x, trunk_width.y) * 1.3
			_add_solid(_wood, _upright(spot, _rng.randf_range(0.4, 1.3), width, 0.12))
	for _i: int in logs:
		var spot: Vector3 = _free_spot(false)
		if spot != Vector3.INF:
			_add_log(spot)
	for _i: int in stones:
		var spot: Vector3 = _free_spot(false)
		if spot == Vector3.INF:
			continue
		var size: float = _rng.randf_range(0.4, 1.4)
		var turn: Basis = Basis.from_euler(Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * TAU, _rng.randf_range(-0.5, 0.5)))
		_add_solid(_stones, Transform3D(_sized(turn, Vector3(size, size * _rng.randf_range(0.5, 0.9), size * _rng.randf_range(0.7, 1.2))), spot + Vector3.UP * size * 0.25))
	_paint(_wood, trunk_material)
	_paint(_stones, stone_material)


## A place in the forest, outside every clear rectangle and, if [param spaced], at least
## [member spacing] from every tree and stump (and then taken). [constant Vector3.INF] if none was found.
func _free_spot(spaced: bool) -> Vector3:
	for attempt: int in 30:
		var spot: Vector3 = Vector3(_rng.randf_range(_outer.position.x, _outer.end.x), 0.0, _rng.randf_range(_outer.position.y, _outer.end.y))
		if _clear.any(func(rect: Rect2) -> bool: return rect.has_point(Vector2(spot.x, spot.z))):
			continue
		if spaced and not _is_free(spot):
			continue
		if spaced:
			var cell: Vector2i = _cell_of(spot)
			var taken: PackedVector3Array = _grid.get(cell, PackedVector3Array())
			taken.append(spot)
			_grid[cell] = taken
		return spot
	return Vector3.INF


func _cell_of(spot: Vector3) -> Vector2i:
	return Vector2i(floori(spot.x / spacing), floori(spot.z / spacing))


func _is_free(spot: Vector3) -> bool:
	var cell: Vector2i = _cell_of(spot)
	for dx: int in [-1, 0, 1]:
		for dz: int in [-1, 0, 1]:
			for other: Vector3 in _grid.get(cell + Vector2i(dx, dz), PackedVector3Array()):
				if other.distance_to(spot) < spacing:
					return false
	return true


## [param turn] with its axes as long as [param size].
func _sized(turn: Basis, size: Vector3) -> Basis:
	return Basis(turn.x * size.x, turn.y * size.y, turn.z * size.z)


## A box standing on [param base], [param height] tall, leaning up to [param lean] radians.
func _upright(base: Vector3, height: float, width: float, lean: float) -> Transform3D:
	var turn: Basis = Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-lean, lean))
	var sunk: Vector3 = base + Vector3.DOWN * 0.2
	return Transform3D(_sized(turn, Vector3(width, height, width)), sunk + turn.y * height * 0.5)


## A box from [param from], [param length] long along [param direction].
func _along(from: Vector3, direction: Vector3, length: float, width: float) -> Transform3D:
	var up: Vector3 = direction.normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var turn: Basis = Basis(side, up, side.cross(up))
	return Transform3D(_sized(turn, Vector3(width, length, width)), from + up * length * 0.5)


## A crooked tree: a trunk in two leaning parts, branches reaching up and twigs at their ends.
func _add_tree(base: Vector3) -> void:
	var height: float = _rng.randf_range(tree_height.x, tree_height.y)
	var width: float = _rng.randf_range(trunk_width.x, trunk_width.y)
	var lower: Transform3D = _upright(base, height * 0.55, width, 0.12)
	_add_solid(_wood, lower)
	var kink: Vector3 = lower.origin + lower.basis.y * 0.5
	var top_way: Vector3 = (lower.basis.y.normalized() + Vector3(_rng.randf_range(-0.3, 0.3), 0.0, _rng.randf_range(-0.3, 0.3))).normalized()
	var upper: Transform3D = _along(kink - top_way * 0.1, top_way, height * 0.5, width * 0.75)
	_wood.append(upper)
	for _i: int in _rng.randi_range(2, 4):
		var share: float = _rng.randf_range(0.2, 0.95)
		var at: Vector3 = upper.origin + upper.basis.y * (share - 0.5)
		var yaw: float = _rng.randf() * TAU
		var pitch: float = _rng.randf_range(0.5, 1.15)
		var way: Vector3 = Vector3(sin(pitch) * cos(yaw), cos(pitch), sin(pitch) * sin(yaw))
		var length: float = _rng.randf_range(1.0, 2.4) * height / 6.0
		_wood.append(_along(at, way, length, width * 0.38))
		var tip: Vector3 = at + way * length * _rng.randf_range(0.6, 0.95)
		for _j: int in _rng.randi_range(1, 2):
			var twig_way: Vector3 = (way + Vector3.UP * _rng.randf_range(0.4, 1.4) + Vector3(_rng.randf_range(-0.6, 0.6), 0.0, _rng.randf_range(-0.6, 0.6))).normalized()
			_wood.append(_along(tip, twig_way, _rng.randf_range(0.4, 1.0), 0.07))


## A trunk lying on the ground.
func _add_log(spot: Vector3) -> void:
	var width: float = _rng.randf_range(0.35, 0.55)
	var length: float = _rng.randf_range(3.0, 6.0)
	var yaw: float = _rng.randf() * TAU
	var way: Vector3 = Vector3(cos(yaw), _rng.randf_range(-0.06, 0.06), sin(yaw))
	_add_solid(_wood, _along(spot + Vector3.UP * width * 0.4 - way * length * 0.5, way, length, width))


## Draws [param piece] (a unit box) into [param list] and gives it a collider of its size.
func _add_solid(list: Array[Transform3D], piece: Transform3D) -> void:
	list.append(piece)
	var box: BoxShape3D = BoxShape3D.new()
	box.size = piece.basis.get_scale()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.transform = Transform3D(piece.basis.orthonormalized(), piece.origin)
	_body.add_child(shape)


func _paint(pieces: Array[Transform3D], material: Material) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.material = material
	var tiles: Dictionary[Vector2i, Array] = {}
	for piece: Transform3D in pieces:
		var key: Vector2i = Vector2i(floori(piece.origin.x / tile), floori(piece.origin.z / tile))
		if not tiles.has(key):
			tiles[key] = []
		tiles[key].append(piece)
	for key: Vector2i in tiles:
		var list: Array = tiles[key]
		# Placed at its square's middle, so that its distance is measured from there.
		var middle: Vector3 = Vector3((key.x + 0.5) * tile, 0.0, (key.y + 0.5) * tile)
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = box
		multimesh.instance_count = list.size()
		for i: int in list.size():
			var piece: Transform3D = list[i]
			multimesh.set_instance_transform(i, Transform3D(piece.basis, piece.origin - middle))
		var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
		drawn.multimesh = multimesh
		drawn.position = middle
		drawn.visibility_range_end = draw_distance
		add_child(drawn, false, Node.INTERNAL_MODE_BACK)

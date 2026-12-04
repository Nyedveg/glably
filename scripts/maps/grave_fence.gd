@tool
class_name GraveFence
extends Node3D
## An iron fence around a [member size] rectangle centred on this node, or only along its long sides,
## like a passage between rooms; or round the [member cells] of a [DungeonRoom] with gaps at its
## [member doors]. Drawn as two MultiMeshes; behind it stands an
## invisible wall [member wall_height] tall on the bounds layer ([constant HitQuery.BOUNDS_MASK]) that
## only players and enemies meet, so shots and the camera pass between the bars and nobody climbs out.
## Built in [method _ready], also in the editor.

enum End { WALL, GAP, OPEN }

## Length of the pieces [method map_sides] gives, in metres.
const MAP_PIECE: float = 4.0

@export var size: Vector2 = Vector2(40.0, 40.0)
## The south (+Z) and north (-Z) sides: closed, with a [member gap] in the middle, or left out.
@export var south: End = End.GAP
@export var north: End = End.GAP
@export var gap: float = 4.5
@export var post_spacing: float = 2.0
@export var height: float = 2.2
@export var wall_height: float = 40.0
## The rectangles (x, z) of a room it runs round, along every cell edge no other cell shares; set by
## a [DungeonRoom]. Empty: a rectangle of [member size] with ends as [member south] and [member north].
@export var cells: Array[Rect2] = []
## With [member cells]: where gaps of [member gap] open in the outline (x, z), with pillars beside them.
@export var doors: PackedVector2Array = []
@export var iron: Material = preload("res://resources/materials/iron.tres")
@export var stone: Material = preload("res://resources/materials/stone_dark.tres")

## Ends of every side built, two by two, in its own space (x, z), and what [method map_sides] made of
## them, once: fences never move.
var _ends: PackedVector2Array = []
var _world_sides: PackedVector2Array = []
var _bars: Array[Transform3D] = []
var _pillars: Array[Transform3D] = []
var _body: StaticBody3D


func _ready() -> void:
	add_to_group(MapView.FENCE_GROUP)
	_body = StaticBody3D.new()
	_body.collision_layer = HitQuery.BOUNDS_MASK
	_body.collision_mask = 0
	add_child(_body, false, Node.INTERNAL_MODE_BACK)
	if cells.is_empty():
		var x: float = size.x * 0.5
		var z: float = size.y * 0.5
		_side(Vector3(-x, 0.0, z), Vector3(-x, 0.0, -z))
		_side(Vector3(x, 0.0, z), Vector3(x, 0.0, -z))
		_end(z, south)
		_end(-z, north)
	else:
		_outline()
	_paint(_bars, iron)
	_paint(_pillars, stone)


## Ends of its sides in the world (x, z), two by two, cut into pieces a map can show as they are found.
func map_sides() -> PackedVector2Array:
	if _world_sides.is_empty():
		for i: int in range(0, _ends.size(), 2):
			var from: Vector2 = _in_world(_ends[i])
			var to: Vector2 = _in_world(_ends[i + 1])
			var pieces: int = maxi(ceili(from.distance_to(to) / MAP_PIECE), 1)
			for k: int in pieces:
				_world_sides.append(from.lerp(to, float(k) / pieces))
				_world_sides.append(from.lerp(to, float(k + 1) / pieces))
	return _world_sides


func _in_world(point: Vector2) -> Vector2:
	var at: Vector3 = global_transform * Vector3(point.x, 0.0, point.y)
	return Vector2(at.x, at.z)


func _end(at: float, kind: End) -> void:
	var x: float = size.x * 0.5
	if kind == End.WALL:
		_side(Vector3(-x, 0.0, at), Vector3(x, 0.0, at))
	elif kind == End.GAP:
		_side(Vector3(-x, 0.0, at), Vector3(-gap * 0.5, 0.0, at))
		_side(Vector3(gap * 0.5, 0.0, at), Vector3(x, 0.0, at))
		for side: float in [-1.0, 1.0]:
			_pillars.append(Transform3D(Basis.from_scale(Vector3(0.5, height + 0.5, 0.5)), Vector3(side * gap * 0.5, (height + 0.5) * 0.5, at)))


## Every cell edge that no other cell shares, with its gaps.
func _outline() -> void:
	for cell: Rect2 in cells:
		var corners: Array[Vector2] = [cell.position, Vector2(cell.end.x, cell.position.y), cell.end, Vector2(cell.position.x, cell.end.y)]
		for i: int in 4:
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % 4]
			var middle: Vector2 = (a + b) * 0.5
			# An edge's middle lies straight out from the cell's.
			var beyond: Vector2 = middle + (middle - cell.get_center()).normalized() * 0.5
			if not cells.any(func(other: Rect2) -> bool: return other.has_point(beyond)):
				_with_gaps(a, b)


## A side from [param a] to [param b] (x, z), broken where a door lies on it.
func _with_gaps(a: Vector2, b: Vector2) -> void:
	var length: float = a.distance_to(b)
	var way: Vector2 = (b - a) / length
	var cuts: Array[float] = []
	for door: Vector2 in doors:
		var along: float = (door - a).dot(way)
		if absf((door - a).cross(way)) < 0.05 and along > 0.0 and along < length:
			cuts.append(along)
	cuts.sort()
	var from: float = 0.0
	for cut: float in cuts:
		_side(_flat(a + way * from), _flat(a + way * (cut - gap * 0.5)))
		for edge: float in [cut - gap * 0.5, cut + gap * 0.5]:
			_pillars.append(Transform3D(Basis.from_scale(Vector3(0.5, height + 0.5, 0.5)), _flat(a + way * edge) + Vector3.UP * (height + 0.5) * 0.5))
		from = cut + gap * 0.5
	_side(_flat(a + way * from), _flat(b))


func _flat(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)


## Posts with spikes and two rails from [param from] to [param to], and the wall behind them.
func _side(from: Vector3, to: Vector3) -> void:
	var length: float = from.distance_to(to)
	if length < 0.05:
		return
	_ends.append(Vector2(from.x, from.z))
	_ends.append(Vector2(to.x, to.z))
	var way: Vector3 = (to - from) / length
	var across: Basis = Basis(Vector3.UP.cross(way), Vector3.UP, way)
	var posts: int = maxi(ceili(length / post_spacing), 1)
	for i: int in posts + 1:
		var at: Vector3 = from + way * length * i / posts
		_bars.append(Transform3D(Basis.from_scale(Vector3(0.1, height, 0.1)), at + Vector3.UP * height * 0.5))
		_bars.append(Transform3D(Basis.from_scale(Vector3(0.06, 0.18, 0.06)), at + Vector3.UP * (height + 0.09)))
	for rail_height: float in [0.6, height - 0.3]:
		var rail: Basis = Basis(across.x * 0.07, across.y * 0.07, across.z * length)
		_bars.append(Transform3D(rail, (from + to) * 0.5 + Vector3.UP * rail_height))
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.3, wall_height, length)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.transform = Transform3D(across, (from + to) * 0.5 + Vector3.UP * wall_height * 0.5)
	_body.add_child(shape)


func _paint(pieces: Array[Transform3D], material: Material) -> void:
	if pieces.is_empty():
		return
	var box: BoxMesh = BoxMesh.new()
	box.material = material
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box
	multimesh.instance_count = pieces.size()
	for i: int in pieces.size():
		multimesh.set_instance_transform(i, pieces[i])
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.multimesh = multimesh
	add_child(drawn, false, Node.INTERNAL_MODE_BACK)

class_name RoomPaths
extends RefCounted
## The ways through a [DungeonRoom], for its enemies: a grid of [constant CELL] m over its cells with the
## height of the ground in each (the highest thing in it, felt out from above with a box), and paths over
## it. From cell to cell an enemy walks, climbs up to [constant WALK_UP] (or jumps up to [constant JUMP_UP]
## if it can) and drops up to [constant DROP]. So huts, shelves and tall stones are walked round, low ones
## jumped, pits left by their ramps. Ground under the map's [Water] counts as nobody's. Surveyed a few cells a
## tick; only what stood there then counts.

const CELL: float = 1.0
const WALK_UP: float = 0.6
const JUMP_UP: float = 1.3
const DROP: float = 6.0
## Surveyed from just under a low roof, so rooms inside are found, or from high up where something tall
## stands there.
const UNDER_ROOF: float = 2.9
const FROM_ABOVE: float = 16.0
const LOWEST: float = -8.0
## Ways over something low cost this much more than round it.
const CLIMB_WEIGHT: float = 3.0
## How many cells round a point under water or outside the room the nearest known one is looked for.
const SEARCH: int = 8

var _origin: Vector2
var _size: Vector2i
var _floor_y: float
## Ground below this is under water.
var _water_level: float = -INF
var _heights: PackedFloat32Array = []
var _cells: Array[Vector2i] = []
var _surveyed: int = 0
## Paths for enemies that jump and for those that do not.
var _graphs: Dictionary[bool, AStar3D] = {}
var _box: BoxShape3D = BoxShape3D.new()


func _init(room: DungeonRoom) -> void:
	var whole: Rect2 = room.all_cells()[0]
	for cell: Rect2 in room.all_cells():
		whole = whole.merge(cell)
	_origin = whole.position + Vector2(room.global_position.x, room.global_position.z)
	_floor_y = room.global_position.y
	var water: Water = Water.find(room)
	if water != null:
		_water_level = water.level()
	_size = Vector2i((whole.size / CELL).ceil())
	_heights.resize(_size.x * _size.y)
	_heights.fill(NAN)
	_box.size = Vector3(0.8, 0.1, 0.8)
	for y: int in _size.y:
		for x: int in _size.x:
			if room.has_point(whole.position + (Vector2(x, y) + Vector2.ONE * 0.5) * CELL):
				_cells.append(Vector2i(x, y))


## Surveys up to [param count] more cells; with the last one the paths are laid.
func survey(space: PhysicsDirectSpaceState3D, count: int) -> void:
	if is_ready():
		return
	for i: int in mini(count, _cells.size() - _surveyed):
		var cell: Vector2i = _cells[_surveyed]
		_heights[_index(cell)] = _height_at(space, cell)
		_surveyed += 1
	if _surveyed >= _cells.size():
		_graphs[true] = _lay(JUMP_UP)
		_graphs[false] = _lay(WALK_UP)


func is_ready() -> bool:
	return not _graphs.is_empty()


## Returns true if the way from one point to another is level ground all along, nothing to climb or fall
## over: it can be walked straight.
func is_level(from: Vector3, to: Vector3) -> bool:
	if not is_ready():
		return true
	# Beside a pit's wall the cell it stands in may be the wall's top.
	if absf(height_of(from) - from.y) > WALK_UP:
		return false
	var steps: int = maxi(ceili(Vector2(to.x - from.x, to.z - from.z).length() / (CELL * 0.5)), 1)
	var last: float = NAN
	for i: int in steps + 1:
		var at: Vector3 = from.lerp(to, float(i) / steps)
		var height: float = height_of(at)
		if is_nan(height) or (not is_nan(last) and absf(height - last) > WALK_UP):
			return false
		last = height
	return true


## Returns the points to walk through, the last one at [param to] or as near as it can be reached; empty
## while nothing is known.
func path(from: Vector3, to: Vector3, jumps: bool) -> PackedVector3Array:
	var start: int = _nearest(from)
	var end: int = _nearest(to)
	if not is_ready() or start < 0 or end < 0:
		return PackedVector3Array()
	return _graphs[jumps].get_point_path(start, end, true)


## Returns the place furthest from [param danger] out of a few drawn from those that can be walked to from
## [param from] (without jumping). [param from] itself while nothing is known.
func far_from(danger: Vector3, from: Vector3, random: RandomNumberGenerator) -> Vector3:
	var best: Vector3 = from
	if not is_ready():
		return best
	var graph: AStar3D = _graphs[false]
	var start: int = _nearest(from)
	var furthest: float = -INF
	for i: int in 10:
		var cell: Vector2i = _cells[random.randi_range(0, _cells.size() - 1)]
		var index: int = _index(cell)
		if start < 0 or not graph.has_point(index) or graph.get_id_path(start, index).is_empty():
			continue
		var at: Vector3 = graph.get_point_position(index)
		var distance: float = Vector2(at.x - danger.x, at.z - danger.z).length()
		if distance > furthest:
			furthest = distance
			best = at
	return best


## Height of the ground at a point, NAN outside the room.
func height_of(at: Vector3) -> float:
	var cell: Vector2i = _cell_of(at)
	return _heights[_index(cell)] if _has(cell) else NAN


func _cell_of(at: Vector3) -> Vector2i:
	return Vector2i(((Vector2(at.x, at.z) - _origin) / CELL).floor())


func _has(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, _size).has_point(cell)


func _index(cell: Vector2i) -> int:
	return cell.y * _size.x + cell.x


func _middle(cell: Vector2i) -> Vector3:
	var flat: Vector2 = _origin + (Vector2(cell) + Vector2.ONE * 0.5) * CELL
	return Vector3(flat.x, _floor_y, flat.y)


## The cell at a point, or the one beside it nearest to its height; under water or outside the room the
## nearest known one; -1 if none is near.
func _nearest(at: Vector3) -> int:
	var middle: Vector2i = _cell_of(at)
	var best: int = -1
	var best_distance: float = INF
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var cell: Vector2i = middle + Vector2i(x, y)
			if not _has(cell) or is_nan(_heights[_index(cell)]):
				continue
			var there: Vector3 = _middle(cell)
			# Standing beside a stone is nearer than on top of it.
			var distance: float = Vector2(there.x - at.x, there.z - at.z).length() + absf(_heights[_index(cell)] - at.y) * 1.5
			if distance < best_distance:
				best = _index(cell)
				best_distance = distance
	return best if best >= 0 else _nearest_known(middle)


## The known cell nearest to [param cell], looked for in rings round it; -1 if none is within [constant SEARCH].
func _nearest_known(cell: Vector2i) -> int:
	var from: Vector2i = cell.clamp(Vector2i.ZERO, _size - Vector2i.ONE)
	for ring: int in SEARCH + 1:
		var best: int = -1
		var best_distance: float = INF
		for y: int in range(-ring, ring + 1):
			for x: int in range(-ring, ring + 1):
				var other: Vector2i = from + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != ring or not _has(other) or is_nan(_heights[_index(other)]):
					continue
				var distance: float = Vector2(other - cell).length()
				if distance < best_distance:
					best = _index(other)
					best_distance = distance
		if best >= 0:
			return best
	return -1


func _height_at(space: PhysicsDirectSpaceState3D, cell: Vector2i) -> float:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _box
	query.collision_mask = HitQuery.WORLD_MASK
	query.transform.origin = _middle(cell) + Vector3.UP * UNDER_ROOF
	if not space.intersect_shape(query, 1).is_empty():
		query.transform.origin = _middle(cell) + Vector3.UP * FROM_ABOVE
	var top: float = query.transform.origin.y
	query.motion = Vector3.DOWN * (top - _floor_y - LOWEST)
	var moved: PackedFloat32Array = space.cast_motion(query)
	if moved.is_empty() or moved[0] >= 1.0:
		return NAN
	var height: float = top - _box.size.y * 0.5 + query.motion.y * moved[0]
	return height if height >= _water_level else NAN


func _lay(up: float) -> AStar3D:
	var graph: AStar3D = AStar3D.new()
	graph.reserve_space(_cells.size())
	for cell: Vector2i in _cells:
		var height: float = _heights[_index(cell)]
		if is_nan(height):
			continue
		var lowest: float = height
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if _has(cell + offset) and not is_nan(_heights[_index(cell + offset)]):
				lowest = minf(lowest, _heights[_index(cell + offset)])
		var at: Vector3 = _middle(cell)
		at.y = height
		graph.add_point(_index(cell), at, CLIMB_WEIGHT if height - lowest > WALK_UP else 1.0)
	for cell: Vector2i in _cells:
		if not graph.has_point(_index(cell)):
			continue
		for y: int in range(-1, 2):
			for x: int in range(-1, 2):
				var offset: Vector2i = Vector2i(x, y)
				if offset != Vector2i.ZERO and _can_go(graph, cell, offset, up):
					graph.connect_points(_index(cell), _index(cell + offset), false)
	return graph


## Diagonally only over ground as level as the two cells beside, so no corner is cut.
func _can_go(graph: AStar3D, cell: Vector2i, offset: Vector2i, up: float) -> bool:
	var to: Vector2i = cell + offset
	if not _has(to) or not graph.has_point(_index(to)):
		return false
	var rise: float = _heights[_index(to)] - _heights[_index(cell)]
	if offset.x == 0 or offset.y == 0:
		return rise <= up and rise >= -DROP
	if absf(rise) > WALK_UP:
		return false
	for beside: Vector2i in [cell + Vector2i(offset.x, 0), cell + Vector2i(0, offset.y)]:
		if not graph.has_point(_index(beside)) or absf(_heights[_index(beside)] - _heights[_index(cell)]) > WALK_UP:
			return false
	return true

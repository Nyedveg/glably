class_name MapView
extends Control
## One picture of the explored map with markers on it. Up is where the camera looks.

## Things that can be attacked, shown as targets.
const TARGET_GROUP: StringName = &"map_targets"
## Fences (a [GraveFence]'s sides) are drawn as lines, gates (nodes standing in a way through, along
## their local X) as bright bars, so it shows which room is where.
const FENCE_GROUP: StringName = &"map_fences"
const GATE_GROUP: StringName = &"map_gates"
## Width of a gate on the map, in metres.
const GATE_WIDTH: float = 5.0
const SHADER: Shader = preload("res://shaders/map.gdshader")

@export var is_round: bool = true
## Dark where nothing is known, with a border; without, only what is known is drawn.
@export var has_background: bool = true
@export_range(0.0, 1.0, 0.05) var opacity: float = 1.0
## Metres from the middle to the edge.
@export var reach: float = 24.0
@export var player_color: Color = Color(0.97, 0.97, 1.0)
@export var target_color: Color = Color(0.95, 0.30, 0.34)
@export var ally_color: Color = Color(0.45, 0.90, 0.50)
@export var outline_color: Color = Color(0.10, 0.09, 0.18)
@export var fence_color: Color = Color(0.62, 0.60, 0.78)
@export var gate_color: Color = Color(1.0, 0.80, 0.35)

var map: ExploredMap
## The floor the player is in, drawn over [member map], or null.
var floor_map: ExploredMap
var player: Player
## Degrees, like [member FollowCamera.yaw].
var yaw: float = 0.0

var _plan: ColorRect = ColorRect.new()
var _candidates: Array[WorldItem] = []
var _candidate_places: PackedVector2Array = []
## What the candidates were found for, so they are found again only when something changed.
var _candidates_state: Array = []
var _markers: Control = Control.new()
var _material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Fences and gates are lines that may run out of the picture.
	clip_contents = true
	_material.shader = SHADER
	_material.set_shader_parameter(&"has_background", has_background)
	_material.set_shader_parameter(&"opacity", opacity)
	# Arrows and targets stay easier to see than the ground.
	_markers.modulate.a = lerpf(opacity, 1.0, 0.5)
	_plan.material = _material
	for child: Control in [_plan, _markers]:
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		child.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(child)
	_markers.draw.connect(_draw_markers)


func _process(_delta: float) -> void:
	if map == null or not is_visible_in_tree():
		return
	var per_pixel: float = metres_per_pixel()
	var plan_size: Vector2 = Vector2(map.texture.get_size()) * ExploredMap.METRES_PER_PIXEL
	_material.set_shader_parameter(&"plan", map.texture)
	_material.set_shader_parameter(&"center", map.to_uv(_player_position()))
	_material.set_shader_parameter(&"step_right", right() * per_pixel / plan_size)
	_material.set_shader_parameter(&"step_down", -forward() * per_pixel / plan_size)
	_material.set_shader_parameter(&"size_pixels", size)
	_material.set_shader_parameter(&"is_round", is_round)
	_material.set_shader_parameter(&"has_floor", floor_map != null)
	if floor_map != null:
		var floor_size: Vector2 = Vector2(floor_map.texture.get_size()) * ExploredMap.METRES_PER_PIXEL
		_material.set_shader_parameter(&"floor_plan", floor_map.texture)
		_material.set_shader_parameter(&"floor_center", floor_map.to_uv(_player_position()))
		_material.set_shader_parameter(&"floor_step_right", right() * per_pixel / floor_size)
		_material.set_shader_parameter(&"floor_step_down", -forward() * per_pixel / floor_size)
		_material.set_shader_parameter(&"floor_extent", floor_map.bounds.size / floor_size)
	_markers.queue_redraw()


## Returns true if a point is explored on the map shown there: the floor inside it, else the level.
func is_known(where: Vector2) -> bool:
	if floor_map != null and floor_map.bounds.has_point(where):
		return floor_map.is_known(where)
	return map.is_known(where)


## World XZ direction that is up on the map.
func forward() -> Vector2:
	return Vector2(-sin(deg_to_rad(yaw)), -cos(deg_to_rad(yaw)))


## World XZ direction that is right on the map.
func right() -> Vector2:
	return Vector2(cos(deg_to_rad(yaw)), -sin(deg_to_rad(yaw)))


func metres_per_pixel() -> float:
	return reach * 2.0 / minf(size.x, size.y)


## Where a point on the world XZ plane is in this picture.
func to_screen(point: Vector2) -> Vector2:
	return projection() * point


## Turns points on the world XZ plane into positions in this picture. For many points, ask once.
func projection() -> Transform2D:
	var scale_factor: float = 1.0 / metres_per_pixel()
	var across: Vector2 = right() * scale_factor
	var up: Vector2 = forward() * scale_factor
	var turned: Transform2D = Transform2D(Vector2(across.x, -up.x), Vector2(across.y, -up.y), Vector2.ZERO)
	turned.origin = size * 0.5 - turned * _player_position()
	return turned


## Returns true if a position in this picture is inside its frame.
func is_inside(at: Vector2, margin: float = 4.0) -> bool:
	if is_round:
		return at.distance_to(size * 0.5) <= size.x * 0.5 - margin
	return Rect2(Vector2.ZERO, size).grow(-margin).has_point(at)


func _player_position() -> Vector2:
	var where: Vector3 = player.get_global_transform_interpolated().origin
	return Vector2(where.x, where.z)


func _draw_markers() -> void:
	if map == null:
		return
	var project: Transform2D = projection()
	_draw_fences(project)
	for world_item: WorldItem in items_to_draw(project):
		_draw_item(project * _ground_position(world_item), world_item.item)
	for node: Node in get_tree().get_nodes_in_group(TARGET_GROUP):
		_draw_target(node as Node3D, project)
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		if node != player:
			_draw_ally(node as Node3D)
	for node: Node in get_tree().get_nodes_in_group(Familiar.GROUP):
		var at: Vector2 = project * _ground_position(node as Node3D)
		if is_inside(at):
			_markers.draw_circle(at, 2.5, outline_color)
			_markers.draw_circle(at, 1.5, ally_color)
	for ping: Talk.Ping in Talk.shown():
		_draw_ping(ping.place())
	var middle: Vector2 = size * 0.5
	_draw_arrow(middle, Vector2.UP, 5.0, player_color)


## Returns the items that are shown now, from the lowest tier to the highest. Those about to vanish
## blink.
func items_to_draw(project: Transform2D) -> Array[WorldItem]:
	var center: Vector2 = _player_position()
	# What is known only changes when the player gets into another cell.
	var state: Array = [get_tree().get_node_count_in_group(WorldItem.GROUP), map, floor_map, Vector2i((center / ExploredMap.CELL).floor()), reach]
	if state != _candidates_state:
		_candidates_state = state
		_refresh_candidates(center)
	# Inside the frame, the same test as [method is_inside], written out: it runs for every item.
	var middle: Vector2 = size * 0.5
	var radius: float = size.x * 0.5 - 4.0
	var frame: Rect2 = Rect2(Vector2.ZERO, size).grow(-4.0)
	var result: Array[WorldItem] = []
	for i: int in _candidates.size():
		var at: Vector2 = project * _candidate_places[i]
		var is_in_frame: bool = at.distance_squared_to(middle) <= radius * radius if is_round else frame.has_point(at)
		if is_in_frame and is_instance_valid(_candidates[i]) and _candidates[i].is_shown():
			result.append(_candidates[i])
	return result


## Items near enough and explored, from the lowest tier to the highest. Finding them every frame was
## the largest cost of the map.
func _refresh_candidates(center: Vector2) -> void:
	# Nothing further than the corner of the frame, plus a cell the player may move meanwhile.
	var limit: float = reach * 1.5 + ExploredMap.CELL * 1.5
	var by_rank: Array[Array] = []
	by_rank.resize(ItemQuality.all().size())
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		var world_item: WorldItem = node as WorldItem
		var where: Vector2 = _ground_position(world_item)
		if where.distance_squared_to(center) <= limit * limit and is_known(where):
			by_rank[world_item.item.quality.rank].append(world_item)
	_candidates.clear()
	_candidate_places.clear()
	for items: Array in by_rank:
		for world_item: WorldItem in items:
			_candidates.append(world_item)
			_candidate_places.append(_ground_position(world_item))


## Fences and gates where they are explored.
func _draw_fences(project: Transform2D) -> void:
	for node: Node in get_tree().get_nodes_in_group(FENCE_GROUP):
		var sides: PackedVector2Array = (node as GraveFence).map_sides()
		for i: int in range(0, sides.size(), 2):
			if is_known((sides[i] + sides[i + 1]) * 0.5):
				_markers.draw_line(project * sides[i], project * sides[i + 1], fence_color, 1.0)
	for node: Node in get_tree().get_nodes_in_group(GATE_GROUP):
		var gate: Node3D = node as Node3D
		var at: Vector2 = _ground_position(gate)
		if not is_known(at):
			continue
		var along: Vector2 = Vector2(gate.global_basis.x.x, gate.global_basis.x.z).normalized() * GATE_WIDTH * 0.5
		_markers.draw_line(project * (at - along), project * (at + along), outline_color, 5.0)
		_markers.draw_line(project * (at - along), project * (at + along), gate_color, 3.0)


## Items and targets: only where the map has been explored, and only inside the frame.
func _is_found(where: Vector2, project: Transform2D) -> bool:
	return is_inside(project * where) and is_known(where)


func _ground_position(node: Node3D) -> Vector2:
	var where: Vector3 = node.global_position
	return Vector2(where.x, where.z)


## The colour is the tier; a square is regular gear, two squares a set piece, a ring a relic.
func _draw_item(at: Vector2, item: ItemInstance) -> void:
	var color: Color = item.color()
	match item.data.category:
		ItemData.Category.RELIC:
			_markers.draw_circle(at, 4.0, outline_color)
			_markers.draw_arc(at, 2.5, 0.0, TAU, 12, color, 1.5)
		ItemData.Category.SET:
			for side: float in [-1.5, 1.5]:
				_draw_square(at + Vector2(side, side), color)
		_:
			_draw_square(at, color)


func _draw_square(at: Vector2, color: Color) -> void:
	_markers.draw_rect(Rect2(at - Vector2.ONE * 2.0, Vector2.ONE * 4.0), outline_color)
	_markers.draw_rect(Rect2(at - Vector2.ONE, Vector2.ONE * 2.0), color)


## Returns true for a target that is there and up: one that falls is off the map at once, though its bones
## still lie there.
static func is_marked(node: Node3D) -> bool:
	var stats: Stats = Stats.find_in(node)
	return node.is_visible_in_tree() and (stats == null or not stats.is_dead())


func _draw_target(node: Node3D, project: Transform2D) -> void:
	if not is_marked(node):
		return
	var where: Vector2 = _ground_position(node)
	if not _is_found(where, project):
		return
	var at: Vector2 = project * where
	var points: PackedVector2Array = [at + Vector2(0, -3.5), at + Vector2(3.5, 0), at + Vector2(0, 3.5), at + Vector2(-3.5, 0)]
	_markers.draw_colored_polygon(points, outline_color)
	_markers.draw_rect(Rect2(at - Vector2.ONE * 1.5, Vector2.ONE * 3.0), target_color)


## Other players and pings are always shown. Out of range they sit at the edge.
func _draw_ally(node: Node3D) -> void:
	var at: Vector2 = to_screen(Vector2(node.global_position.x, node.global_position.z))
	if is_inside(at):
		_markers.draw_circle(at, 3.0, outline_color)
		_markers.draw_circle(at, 2.0, ally_color)
	else:
		_draw_at_edge(at, ally_color)


func _draw_ping(place: Vector3) -> void:
	var at: Vector2 = to_screen(Vector2(place.x, place.z))
	if is_inside(at):
		_markers.draw_arc(at, 5.0, 0.0, TAU, 16, outline_color, 3.0)
		_markers.draw_arc(at, 5.0, 0.0, TAU, 16, PingMark.COLOR, 1.0)
	else:
		_draw_at_edge(at, PingMark.COLOR)


func _draw_at_edge(at: Vector2, color: Color) -> void:
	var middle: Vector2 = size * 0.5
	var direction: Vector2 = (at - middle).normalized()
	_draw_arrow(middle + direction * (minf(size.x, size.y) * 0.5 - 6.0), direction, 4.0, color)


func _draw_arrow(at: Vector2, direction: Vector2, radius: float, color: Color) -> void:
	var side: Vector2 = direction.orthogonal()
	for part: Array in [[radius + 1.5, outline_color], [radius, color]]:
		var length: float = part[0]
		var fill: Color = part[1]
		_markers.draw_colored_polygon(PackedVector2Array([
			at + direction * length, at - direction * length * 0.8 + side * length * 0.75, at - direction * length * 0.8 - side * length * 0.75,
		]), fill)

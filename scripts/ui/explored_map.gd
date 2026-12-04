class_name ExploredMap
extends RefCounted
## Plan of the level, filled in where the player has been.
##
## The world is felt out from above with rays, one cell at a time, so any level works without
## preparation. Only solid world geometry is drawn. This is what one player knows, not part of
## the simulation. A [MapFloor] gets its own, with rays only inside its box.

## Size of one revealed cell, and pixels along its side.
const CELL: float = 2.0
const PIXELS: int = 4
const METRES_PER_PIXEL: float = CELL / PIXELS
## Rays of the whole level start this high and end this low.
const TOP: float = 60.0
const BOTTOM: float = -8.0
## Drawing is uploaded at most every this many calls of [method process], unless it is done.
const UPLOAD_EVERY: int = 6
## Height difference that is drawn as an edge.
const EDGE_HEIGHT: float = 0.5
const EDGE_SHADE: float = 0.55
const PATCH_GROUP: StringName = &"map_patches"
const DEFAULT_COLOR: Color = Color(0.55, 0.55, 0.62)

var bounds: Rect2
var texture: ImageTexture
## Rays start this high and end this low.
var top: float = TOP
var bottom: float = BOTTOM
## How often the texture was uploaded, for checks.
var uploads: int = 0

var _image: Image
var _size: Vector2i
var _cells: Vector2i
var _known: PackedByteArray = PackedByteArray()
var _heights: PackedFloat32Array = PackedFloat32Array()
var _queue: Array[Vector2i] = []
## Colour of each collider, by its id. Looking it up for every pixel was slow.
var _colors: Dictionary[RID, Color] = {}
var _last_center: Vector2i = Vector2i(-1, -1)
var _last_radius: float = -1.0
var _since_upload: int = 0
var _is_dirty: bool = false


func _init(world_bounds: Rect2, ray_top: float = TOP, ray_bottom: float = BOTTOM) -> void:
	bounds = world_bounds
	top = ray_top
	bottom = ray_bottom
	_cells = Vector2i((bounds.size / CELL).ceil())
	_size = _cells * PIXELS
	_known.resize(_cells.x * _cells.y)
	_heights.resize(_size.x * _size.y)
	_heights.fill(NAN)
	_image = Image.create(_size.x, _size.y, false, Image.FORMAT_RGBA8)
	texture = ImageTexture.create_from_image(_image)


## Marks everything around a point as explored. Drawing it follows in [method process]. Nothing
## new happens until the point is in another cell.
func explore(center: Vector2, radius: float) -> void:
	if _cell_at(center) == _last_center and radius == _last_radius:
		return
	_last_center = _cell_at(center)
	_last_radius = radius
	var first: Vector2i = _cell_at(center - Vector2.ONE * radius)
	var last: Vector2i = _cell_at(center + Vector2.ONE * radius)
	for y: int in range(maxi(first.y, 0), mini(last.y, _cells.y - 1) + 1):
		for x: int in range(maxi(first.x, 0), mini(last.x, _cells.x - 1) + 1):
			var cell: Vector2i = Vector2i(x, y)
			var middle: Vector2 = bounds.position + (Vector2(cell) + Vector2.ONE * 0.5) * CELL
			if _known[_index(cell)] == 0 and middle.distance_to(center) <= radius:
				_known[_index(cell)] = 1
				_queue.append(cell)


## Draws up to [param max_cells] explored cells. Spread over frames to avoid hitches.
func process(world: World3D, tree: SceneTree, max_cells: int) -> void:
	if not _queue.is_empty():
		var patches: Array[Node] = tree.get_nodes_in_group(PATCH_GROUP)
		for i: int in mini(max_cells, _queue.size()):
			_draw_cell(world.direct_space_state, _queue.pop_back(), patches)
		_is_dirty = true
	_since_upload += 1
	# The whole picture is uploaded at once, so not every tick.
	if _is_dirty and (_queue.is_empty() or _since_upload >= UPLOAD_EVERY):
		texture.update(_image)
		uploads += 1
		_is_dirty = false
		_since_upload = 0


## Returns true if a point on the world XZ plane has been explored.
func is_known(point: Vector2) -> bool:
	var cell: Vector2i = _cell_at(point)
	if not Rect2i(Vector2i.ZERO, _cells).has_point(cell):
		return false
	return _known[_index(cell)] == 1


## Returns true once everything explored so far has been drawn.
func is_up_to_date() -> bool:
	return _queue.is_empty()


## Position on the texture, 0 to 1.
func to_uv(point: Vector2) -> Vector2:
	return (point - bounds.position) / (Vector2(_size) * METRES_PER_PIXEL)


## Colour drawn at a point. Transparent if nothing is known there.
func color_at(point: Vector2) -> Color:
	var pixel: Vector2i = Vector2i(((point - bounds.position) / METRES_PER_PIXEL).floor())
	if not Rect2i(Vector2i.ZERO, _size).has_point(pixel):
		return Color.TRANSPARENT
	return _image.get_pixelv(pixel)


func _cell_at(point: Vector2) -> Vector2i:
	return Vector2i(((point - bounds.position) / CELL).floor())


func _index(cell: Vector2i) -> int:
	return cell.y * _cells.x + cell.x


func _draw_cell(space: PhysicsDirectSpaceState3D, cell: Vector2i, patches: Array[Node]) -> void:
	var area: Rect2 = Rect2(bounds.position + Vector2(cell) * CELL, Vector2.ONE * CELL)
	var near: Array[Node] = patches.filter(func(node: Node) -> bool: return (node as BlockoutPatch).area().intersects(area))
	for y: int in PIXELS:
		for x: int in PIXELS:
			_draw_pixel(space, cell * PIXELS + Vector2i(x, y), near)


func _draw_pixel(space: PhysicsDirectSpaceState3D, pixel: Vector2i, patches: Array[Node]) -> void:
	var at: Vector2 = bounds.position + (Vector2(pixel) + Vector2.ONE * 0.5) * METRES_PER_PIXEL
	var hit: Dictionary = _find_surface(space, at)
	if hit.is_empty():
		return
	var point: Vector3 = hit["position"]
	_heights[pixel.y * _size.x + pixel.x] = point.y
	var color: Color = _color_of(hit["collider"] as Node, point, patches)
	var shade: float = 0.8 + clampf(point.y / 10.0, 0.0, 1.0) * 0.3
	if _is_edge(pixel, point.y):
		shade *= EDGE_SHADE
	_image.set_pixelv(pixel, Color(color.r * shade, color.g * shade, color.b * shade, 1.0))


## Highest solid surface. Things that move or can be hit are not part of the level.
func _find_surface(space: PhysicsDirectSpaceState3D, at: Vector2) -> Dictionary:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(at.x, top, at.y), Vector3(at.x, bottom, at.y), HitQuery.WORLD_MASK)
	for attempt: int in 4:
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			return hit
		var body: CollisionObject3D = hit["collider"] as CollisionObject3D
		if not body is RigidBody3D and not body.is_in_group(MapView.TARGET_GROUP):
			return hit
		query.exclude = query.exclude + [body.get_rid()]
	return {}


## An edge is where the ground beside it is clearly lower.
func _is_edge(pixel: Vector2i, height: float) -> bool:
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var other: Vector2i = pixel + offset
		if Rect2i(Vector2i.ZERO, _size).has_point(other):
			var other_height: float = _heights[other.y * _size.x + other.x]
			if not is_nan(other_height) and height - other_height > EDGE_HEIGHT:
				return true
	return false


func _color_of(body: Node, point: Vector3, patches: Array[Node]) -> Color:
	for node: Node in patches:
		var patch: BlockoutPatch = node as BlockoutPatch
		if patch.covers(point):
			return _base_color(patch.material)
	var id: RID = (body as CollisionObject3D).get_rid()
	if not _colors.has(id):
		_colors[id] = _body_color(body)
	return _colors[id]


func _body_color(body: Node) -> Color:
	if body is BlockoutBox:
		return _base_color((body as BlockoutBox).material)
	if body is BlockoutRamp:
		return _base_color((body as BlockoutRamp).material)
	if body is SandIsland:
		return _base_color((body as SandIsland).material)
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		if mesh != null and mesh.get_surface_count() > 0:
			return _base_color(mesh.surface_get_material(0))
	return DEFAULT_COLOR


static func _base_color(material: Material) -> Color:
	var shader_material: ShaderMaterial = material as ShaderMaterial
	if shader_material == null:
		return DEFAULT_COLOR
	var value: Variant = shader_material.get_shader_parameter(&"base_color")
	if value is Color:
		var color: Color = value
		return color
	return DEFAULT_COLOR

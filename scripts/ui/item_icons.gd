class_name ItemIcons
extends Node
## Renders item models into icons, one viewport per kind of item and skin. No image files involved.

## Space left around the model.
const MARGIN: float = 1.12

@export var cell_size: int = 24

## Icons of skins beyond this many are thrown away, oldest first.
const MAX_SKINS: int = 60

## By item id, pattern and version.
var _viewports: Dictionary[String, SubViewport] = {}
var _skins: Array[String] = []


## Returns the icon of an item. It is rendered once, on first use. Drawn smaller than its cells, pass
## the size: a shrunk picture loses whole rows of pixels, and with them thin blades and shafts.
func get_icon(item: ItemInstance, pixels: Vector2i = Vector2i.ZERO) -> Texture2D:
	var cells: Vector2i = item.data.grid_size * cell_size
	if pixels == Vector2i.ZERO or pixels == cells:
		return _texture(item, key_of(item), cells)
	return _texture(item, "%s %v" % [key_of(item), pixels], pixels)


## Returns a square picture of an item.
func get_portrait(item: ItemInstance, pixels: int) -> Texture2D:
	return _texture(item, "%s portrait %d" % [key_of(item), pixels], Vector2i.ONE * pixels)


## Returns what tells icons apart. Items without a skin share one.
static func key_of(item: ItemInstance) -> String:
	if item.data is ConsumableData and (item.data as ConsumableData).has_size():
		return "%s %d" % [item.data.id, ConsumableData.size_of(item.quality)]
	if item.data is ConsumableData and (item.data as ConsumableData).is_scrap and item.has_tier():
		return "%s %d" % [item.data.id, item.quality.rank]
	if item.data.skin == null:
		return item.data.id
	return "%s %d %d" % [item.data.id, item.pattern, item.version]


func _texture(item: ItemInstance, key: String, size: Vector2i) -> Texture2D:
	if not _viewports.has(key):
		_viewports[key] = _create(item, size)
		if item.data.skin != null:
			_skins.append(key)
			_trim_skins()
	return _viewports[key].get_texture()


func _trim_skins() -> void:
	while _skins.size() > MAX_SKINS:
		var oldest: String = _skins.pop_front()
		_viewports[oldest].queue_free()
		_viewports.erase(oldest)


func _create(item: ItemInstance, size: Vector2i) -> SubViewport:
	var data: ItemData = item.data
	var viewport: SubViewport = SubViewport.new()
	viewport.size = size
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Smaller than its cells, parts thinner than a pixel would vanish; samples keep them faint.
	if size.x < data.grid_size.x * cell_size:
		viewport.msaa_3d = Viewport.MSAA_8X
	add_child(viewport)
	var model: Node3D = item.create_model()
	model.rotation_degrees = data.icon_rotation
	viewport.add_child(model)
	var bounds: AABB = _bounds_of(model)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var aspect: float = float(viewport.size.x) / viewport.size.y
	camera.size = maxf(bounds.size.y, bounds.size.x / aspect) * MARGIN
	if data is ConsumableData and (data as ConsumableData).has_size():
		# One scale for every size, so larger ones look larger: the largest fills the icon.
		camera.size *= ConsumableData.SIZE_SCALES.max() / model.scale.x
	camera.position = bounds.get_center() + Vector3(0.0, 0.0, 5.0)
	camera.environment = _environment()
	viewport.add_child(camera)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40.0, 35.0, 0.0)
	viewport.add_child(light)
	return viewport


func _environment() -> Environment:
	var environment: Environment = Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.75, 0.95)
	environment.ambient_light_energy = 0.5
	return environment


## Box around all meshes and multimeshes (a letter's pixels) of a model, in the space of its parent.
static func _bounds_of(model: Node3D) -> AABB:
	var bounds: AABB = AABB()
	var is_first: bool = true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false) + model.find_children("*", "MultiMeshInstance3D", true, false):
		var mesh: GeometryInstance3D = node as GeometryInstance3D
		var local: AABB = model.transform * mesh.transform * mesh.get_aabb()
		bounds = local if is_first else bounds.merge(local)
		is_first = false
	return bounds

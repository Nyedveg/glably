class_name WorldPanel
extends MeshInstance3D
## A small panel beside or above something. It either stands in the world, as if it was part of it:
## hidden by what is in front of it and dithered like everything else, always turned to the camera and
## as large as its picture has pixels, so that text stays sharp. Or, [member on_screen], it is drawn
## over the picture at the place of the thing, so that nothing in the world hides it (prompts).

const SHADER: Shader = preload("res://shaders/world_panel.gdshader")
## Further away than this it is not shown, unless [member max_distance] says otherwise.
const MAX_DISTANCE: float = 40.0
## Pictures per second. What moves on them, moves slowly.
const REFRESH_RATE: float = 12.0
## Kept free at the edges of the screen.
const MARGIN: float = 4.0
## Canvas layer of panels on the screen: with the HUD, above the dither of the 3D picture.
const SCREEN_LAYER: int = 1

## What is shown. Set before it is added.
var content: WorldPanelContent
## The point it belongs to, in the world.
var anchor: Vector3 = Vector3.ZERO
## Off to hide it.
var active: bool = false
## On which side of the thing it would rather stand.
var prefers_left: bool = false
## Moves onto the screen if the thing is at its edge.
var keeps_on_screen: bool = true
## Pixels it floats up and down.
var sway: float = 1.5
var max_distance: float = MAX_DISTANCE
## Drawn over the picture instead of standing in the world. Set before it is added.
var on_screen: bool = false

## Renders the picture of a panel in the world; null on the screen.
var _viewport: SubViewport
var _age: float = 0.0
var _refresh_left: float = 0.0


## Makes a panel, in the world or on the screen.
static func create(new_content: WorldPanelContent, is_on_screen: bool = false) -> WorldPanel:
	var panel: WorldPanel = WorldPanel.new()
	panel.content = new_content
	panel.on_screen = is_on_screen
	return panel


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# After the camera has moved.
	process_priority = 100
	visible = false
	if on_screen:
		var layer: CanvasLayer = CanvasLayer.new()
		layer.layer = SCREEN_LAYER
		add_child(layer)
		layer.add_child(content)
		content.visible = false
		return
	_viewport = SubViewport.new()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = VisualLayers.ITEM
	mesh = QuadMesh.new()
	_viewport.transparent_bg = true
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_viewport)
	_viewport.add_child(content)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"picture", _viewport.get_texture())
	material_override = material


func _process(delta: float) -> void:
	_age += delta
	var camera: Camera3D = get_viewport().get_camera_3d()
	visible = active and camera != null and _is_near(camera)
	if on_screen:
		content.visible = visible
	if not visible:
		_refresh_left = 0.0
		return
	_place(camera)
	_refresh_left -= delta
	if _refresh_left <= 0.0:
		refresh()


## Draws the picture anew.
func refresh() -> void:
	_refresh_left = 1.0 / REFRESH_RATE
	content.queue_redraw()
	if _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _is_near(camera: Camera3D) -> bool:
	return not camera.is_position_behind(anchor) and camera.global_position.distance_to(anchor) < max_distance


## Puts the quad, or the picture on the screen, exactly onto whole pixels.
func _place(camera: Camera3D) -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var at: Vector2 = camera.unproject_position(anchor).round()
	var picture: Vector2i = content.picture_size()
	var was_flipped: bool = content.is_flipped
	content.is_flipped = content.can_flip() and _stands_left(at.x, picture.x, screen.x)
	if Vector2i(content.size) != picture:
		content.size = picture
		if _viewport != null:
			_viewport.size = picture
		refresh()
	elif content.is_flipped != was_flipped:
		refresh()
	var depth: float = (anchor - camera.global_position).dot(-camera.global_basis.z)
	var per_pixel: float = metres_per_pixel(camera, depth, screen.y)
	var middle: Vector2 = at + content.offset() + Vector2(0.0, roundf(sin(_age * 2.0) * sway))
	if keeps_on_screen:
		var half: Vector2 = Vector2(picture) * 0.5 + Vector2.ONE * MARGIN
		middle = middle.clamp(half.ceil(), (screen - half).floor())
	if on_screen:
		content.position = middle - Vector2(picture) * 0.5
		return
	var scaled: Basis = camera.global_basis.orthonormalized()
	scaled.x *= picture.x * per_pixel
	scaled.y *= picture.y * per_pixel
	global_transform = Transform3D(scaled, camera.project_position(middle, depth))


## Where there is room, and otherwise where it wants to.
func _stands_left(x: float, width: float, screen_width: float) -> bool:
	if x + width > screen_width - MARGIN:
		return true
	return prefers_left and x - width > MARGIN


## Size of a screen pixel at a distance in front of the camera.
static func metres_per_pixel(camera: Camera3D, depth: float, screen_height: float) -> float:
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return camera.size / screen_height
	return 2.0 * depth * tan(deg_to_rad(camera.fov) * 0.5) / screen_height

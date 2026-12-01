class_name CharacterView
extends SubViewport
## The own character as the inventory (and, closer, the [RemarkBox]) shows it: a second camera on the real character, from the
## front, that sees only its render layer ([constant VisualLayers.CHARACTER]), so other players,
## items and the level stay out. It shares the world, so it shows exactly what the game shows. Looks
## only: it reads where the character is and changes nothing. Renders only while shown.

## From the body's middle, in body sizes. Framed for a view of 72 x 72, hands and weapons included.
@export var distance: float = 3.8
## Height above the feet that the camera looks at, in body sizes. Above the middle, for the hat.
@export var focus_height: float = 0.7
## Degrees the camera looks down.
@export_range(-45.0, 60.0, 0.5) var pitch: float = 12.0
@export_range(10.0, 90.0, 0.5) var field_of_view: float = 40.0
@export var background: Color = Color(0.17, 0.15, 0.28)
## Its own light, so the character is seen in dark places too.
@export var ambient: Color = Color(0.75, 0.75, 0.95)
@export_range(0.0, 2.0, 0.05) var ambient_energy: float = 0.7

var player: Player

var _camera: Camera3D = Camera3D.new()
var _body: BlobVisual


func _ready() -> void:
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	gui_disable_input = true
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = background
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ambient
	environment.ambient_light_energy = ambient_energy
	_camera.environment = environment
	_camera.cull_mask = VisualLayers.CHARACTER
	_camera.fov = field_of_view
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)


## Films a player.
func bind(new_player: Player) -> void:
	player = new_player
	_body = player.get_node_or_null(^"BlobVisual") as BlobVisual


## Starts or stops rendering.
func set_shown(shown: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if shown else SubViewport.UPDATE_DISABLED
	if shown:
		_place()


## Returns true while it renders.
func is_shown() -> bool:
	return render_target_update_mode != SubViewport.UPDATE_DISABLED


## The camera that films the character.
func camera() -> Camera3D:
	return _camera


func _process(_delta: float) -> void:
	if is_shown():
		_place()


## In front of the character, looking at the middle of its body. The size is the one the body is
## drawn at, which follows a change slowly.
func _place() -> void:
	if player == null or player.movement == null or player.movement.motor == null:
		return
	var grown: float = _body.current_size() if _body != null else player.stats.total_size()
	var facing: Vector2 = player.movement.motor.facing
	var front: Vector3 = Vector3(facing.x, 0.0, facing.y).normalized()
	if front.is_zero_approx():
		front = Vector3.BACK
	var focus: Vector3 = player.get_global_transform_interpolated().origin + Vector3.UP * focus_height * grown
	var away: Vector3 = (front * cos(deg_to_rad(pitch)) + Vector3.UP * sin(deg_to_rad(pitch))) * distance * grown
	_camera.look_at_from_position(focus + away, focus)

class_name BossIntro
extends CanvasLayer
## Films a boss's entrance (see [BossEncounter]) for the player it happens to: a camera at
## [member BossEncounter.view] slowly moves in on the doors, between black bars, with the boss's name once it
## is out; then the player's own camera glides back behind the character, looking at the boss. Meanwhile the
## controls are off ([member LocalInputSource.input_enabled]), so the simulation knows nothing of it.

## Height of a black bar, and seconds until it is there.
const BAR: float = 38.0
const BAR_TIME: float = 0.3

@export var player: Player
@export var camera: FollowCamera
@export var inventory_screen: InventoryScreen
@export var escape_menu: EscapeMenu
## Not shown meanwhile: the HUD, the map, the prompts.
@export var hidden_nodes: Array[Node] = []
## Metres the camera moves in all along.
@export var move_in: float = 1.6
@export var field_of_view: float = 52.0
@export var glide_time: float = 0.9
## Seconds after the doors burst open until the name shows.
@export var name_after: float = 0.7
@export var name_size: int = 24
@export var name_color: Color = Color(0.92, 1.0, 0.9)
@export var outline_color: Color = Color(0.04, 0.06, 0.05)

## What is being filmed, or null.
var encounter: BossEncounter
var _age: float = 0.0
var _eye: Camera3D = Camera3D.new()
var _canvas: Control = Control.new()


func _ready() -> void:
	visible = false
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)
	_eye.fov = field_of_view
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_eye)


func _process(delta: float) -> void:
	if encounter == null:
		encounter = _find()
		if encounter != null:
			_begin()
		return
	if not is_instance_valid(encounter) or not encounter.is_presenting() or player.is_gone:
		_end()
		return
	_age += delta
	# Every frame: a menu that closes meanwhile would give the controls back.
	_set_controls(false)
	_place_eye()
	_canvas.queue_redraw()


## The entrance going on around the player that has a view, or null.
func _find() -> BossEncounter:
	for node: Node in get_tree().get_nodes_in_group(BossEncounter.GROUP):
		var found: BossEncounter = node as BossEncounter
		if found.view != null and found.is_presenting() and (found.room == null or found.room.is_inside(player.global_position)):
			return found
	return null


func _begin() -> void:
	_age = 0.0
	inventory_screen.set_open(false)
	_set_controls(false)
	_show_others(false)
	visible = true
	_place_eye()
	_eye.make_current()


func _end() -> void:
	var boss: Enemy = encounter.boss if is_instance_valid(encounter) else null
	encounter = null
	visible = false
	_show_others(true)
	if is_instance_valid(boss):
		var way: Vector3 = boss.global_position - player.global_position
		camera.yaw = rad_to_deg(atan2(-way.x, -way.z))
	camera.glide_from(_eye, glide_time, false)
	# An open menu gives them back itself.
	if not escape_menu.visible:
		_set_controls(true)


func _set_controls(enabled: bool) -> void:
	var source: LocalInputSource = player.input_source as LocalInputSource
	if source != null:
		source.input_enabled = enabled
	camera.look_enabled = enabled


func _show_others(shown: bool) -> void:
	for node: Node in hidden_nodes:
		node.set(&"visible", shown)


func _place_eye() -> void:
	var whole: float = encounter.rattle_time + encounter.walk_time + encounter.stand_time
	var share: float = smoothstep(0.0, 1.0, clampf(_age / whole, 0.0, 1.0))
	var from: Transform3D = encounter.view.global_transform
	_eye.global_transform = from.translated(-from.basis.z * move_in * share)


func _draw_canvas() -> void:
	var screen: Vector2 = _canvas.size
	var bar: float = roundf(BAR * minf(_age / BAR_TIME, 1.0))
	_canvas.draw_rect(Rect2(0.0, 0.0, screen.x, bar), Color.BLACK)
	_canvas.draw_rect(Rect2(0.0, screen.y - bar, screen.x, bar), Color.BLACK)
	if encounter == null or not is_instance_valid(encounter.boss) or encounter.since_burst() < name_after:
		return
	var title: String = encounter.boss.record_name
	var at: Vector2 = Vector2((screen.x - PixelFont.width_of(title, name_size)) * 0.5, screen.y - BAR - 12.0).floor()
	PixelFont.draw_outlined(_canvas, at, title, name_color, outline_color, name_size)

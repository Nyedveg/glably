class_name RemarkBox
extends CanvasLayer
## What the own character says about a [Remark] it looks at: a box at the bottom of the screen with its
## face filmed live (a [CharacterView]), its class and the line. A remark with a [member Remark.face]
## is someone else talking: their face is filmed instead, like a merchant's portrait, with their name.
## The game goes on meanwhile and the box takes no input. It closes after [member show_time] seconds,
## when the character walks away, or makes way for the next remark.

const SIZE: Vector2 = Vector2(260.0, 64.0)
const PORTRAIT: int = 48
const PADDING: float = 8.0
## Above the bottom of the screen, clear of the HUD.
const BOTTOM: float = 52.0
## How far in front of a speaker's face its portrait is filmed from, and how far above.
const FILM_DISTANCE: float = 1.7
const FILM_LIFT: float = 0.2

@export var player: Player
## Seconds a line shows.
@export var show_time: float = 4.0
## Metres beyond the remark's reach that the character may walk before it closes.
@export var leave_distance: float = 1.0
@export var back_color: Color = Color(0.12, 0.10, 0.21, 0.92)
@export var line_color: Color = Color(0.36, 0.33, 0.54)
@export var text_color: Color = Color(0.95, 0.96, 1.0)

## What is looked at, or null.
var remark: Remark
var line: String = ""

var _left: float = 0.0
var _box: Control = Control.new()
var _view: CharacterView = CharacterView.new()
## Films someone else's face.
var _speaker_view: SubViewport = SubViewport.new()
var _eye: Camera3D = Camera3D.new()


func _ready() -> void:
	visible = false
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_box.draw.connect(_draw_box)
	add_child(_box)
	# Closer than the inventory's view: the face.
	_view.size = Vector2i.ONE * PORTRAIT
	_view.distance = 2.1
	_view.focus_height = 0.55
	_view.pitch = 6.0
	add_child(_view)
	_speaker_view.size = Vector2i.ONE * PORTRAIT
	_speaker_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_eye.fov = 40.0
	# Not the own character, who may stand right in front, nor names and items floating around.
	_eye.cull_mask = VisualLayers.WORLD | VisualLayers.OTHER
	_speaker_view.add_child(_eye)
	add_child(_speaker_view)
	if player != null:
		_view.bind(player)
		player.interactor.interacted.connect(_on_interacted)


## Shows the next line of [param new_remark].
func say(new_remark: Remark) -> void:
	remark = new_remark
	line = remark.next_line()
	_left = show_time
	visible = true
	_view.set_shown(remark.face == null)
	_speaker_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if remark.face != null else SubViewport.UPDATE_DISABLED
	if remark.face != null:
		_film()
	_box.queue_redraw()


func close() -> void:
	visible = false
	remark = null
	_view.set_shown(false)
	_speaker_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


## The name over the line: the speaker's, or the own character's class.
func speaker() -> String:
	if remark != null and remark.face != null:
		return remark.speaker_name
	return InventoryPanel.class_title(player)


## Area of the box on the screen.
func box_rect() -> Rect2:
	var screen: Vector2 = _box.size
	return Rect2(Vector2((screen.x - SIZE.x) * 0.5, screen.y - SIZE.y - BOTTOM).floor(), SIZE)


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(remark) or player.global_position.distance_to(remark.global_position) > remark.reach + leave_distance:
		close()
		return
	if remark.face != null:
		_film()
	_box.queue_redraw()


## Puts the speaker's camera in front of its face.
func _film() -> void:
	var face: Node3D = remark.face
	var front: Vector3 = face.global_basis.z
	front.y = 0.0
	front = front.normalized() if not front.is_zero_approx() else Vector3.BACK
	_eye.global_position = face.global_position + front * FILM_DISTANCE + Vector3.UP * FILM_LIFT
	_eye.look_at(face.global_position + Vector3.UP * FILM_LIFT)


func _on_interacted(target: Interactable) -> void:
	if target is Remark:
		say(target as Remark)


func _draw_box() -> void:
	if remark == null:
		return
	var box: Rect2 = box_rect()
	_box.draw_rect(box, back_color)
	_box.draw_rect(box, line_color, false, 1.0)
	var portrait: Rect2 = Rect2(box.position + Vector2(PADDING, (box.size.y - PORTRAIT) * 0.5).floor(), Vector2.ONE * PORTRAIT)
	_box.draw_texture_rect(_view.get_texture() if remark.face == null else _speaker_view.get_texture(), portrait, false)
	_box.draw_rect(portrait, line_color, false, 1.0)
	var left: float = portrait.end.x + PADDING
	var y: float = box.position.y + PADDING + 8.0
	PixelFont.draw(_box, Vector2(left, y), speaker(), ItemCardView.HEADING)
	y += 12.0
	for row: String in PixelFont.wrap(line, box.end.x - PADDING - left):
		PixelFont.draw(_box, Vector2(left, y), row, text_color)
		y += PixelFont.LINE

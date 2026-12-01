class_name WorldPanelContent
extends Control
## What a [WorldPanel] shows: a slanted plate, with a stem to the thing it belongs to. Override
## [method content_size] and [method draw_content].

const PADDING: float = 5.0
## From the thing to the plate.
const STEM: Vector2 = Vector2(16.0, 12.0)
## How far the plate leans.
const SLANT: float = 4.0

@export var back_color: Color = Color(0.13, 0.11, 0.22)
@export var edge_color: Color = Color(0.62, 0.62, 0.80)
@export var outline_color: Color = Color(0.07, 0.06, 0.13)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
@export var faint_color: Color = Color(0.66, 0.66, 0.84)

## The plate is on the left of the thing instead of the right.
var is_flipped: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# A picture: on the screen it must not take the mouse from the view or from dragging.
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Size of what is on the plate.
func content_size() -> Vector2:
	return Vector2.ZERO


## Draws what is on the plate.
func draw_content(_corner: Vector2) -> void:
	pass


## Colour of the plate.
func plate_color() -> Color:
	return back_color


## Colour of its edge and stem.
func plate_edge() -> Color:
	return edge_color


## Returns true if it may stand on either side.
func can_flip() -> bool:
	return true


## Size of the whole picture, always even.
func picture_size() -> Vector2i:
	var plate: Vector2 = plate_size()
	return _even(plate + Vector2(STEM.x + 1.0, STEM.y + 1.0))


## From the thing to the middle of the picture, in pixels.
func offset() -> Vector2:
	var half: Vector2 = Vector2(picture_size()) * 0.5
	return Vector2(-half.x if is_flipped else half.x, -half.y)


func plate_size() -> Vector2:
	return content_size().ceil() + Vector2(PADDING * 2.0 + SLANT, PADDING * 2.0)


func _draw() -> void:
	var plate: Rect2 = Rect2(Vector2(0.0 if is_flipped else STEM.x, 0.0), plate_size())
	var tip: Vector2 = Vector2(float(picture_size().x) - 1.0 if is_flipped else 1.0, picture_size().y - 1.0)
	var root: Vector2 = Vector2(plate.end.x - 6.0 if is_flipped else plate.position.x + 6.0, plate.end.y - 2.0)
	draw_line(root, tip, outline_color, 4.0)
	draw_colored_polygon(_slanted(plate), outline_color)
	draw_colored_polygon(_slanted(plate.grow(-1.0)), plate_edge())
	draw_colored_polygon(_slanted(plate.grow(-2.0)), plate_color())
	draw_line(root, tip, plate_edge(), 2.0)
	draw_content(plate.position + Vector2(PADDING + SLANT * 0.5, PADDING))


func _slanted(box: Rect2) -> PackedVector2Array:
	return [box.position + Vector2(SLANT, 0.0), Vector2(box.end.x, box.position.y), box.end - Vector2(SLANT, 0.0), Vector2(box.position.x, box.end.y)]


func _even(wanted: Vector2) -> Vector2i:
	return Vector2i(ceili(wanted.x * 0.5) * 2, ceili(wanted.y * 0.5) * 2)

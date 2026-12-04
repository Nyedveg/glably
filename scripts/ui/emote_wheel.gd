class_name EmoteWheel
extends Control
## While the action "emote" (V) is held: a small wheel of [Emote]s. Moving the mouse chooses one, letting go performs
## it ([signal Player.emoted]); let go in the middle nothing happens. The view stands still meanwhile.

## Where they stand: up, right, down, left.
const PLACES: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
const RADIUS: float = 44.0
## How far the mouse must have moved, and how far it counts, in pixels of the screen.
const LEAST: float = 25.0
const MOST: float = 90.0

@export var player: Player
@export var back_color: Color = Color(0.09, 0.07, 0.16, 0.78)
@export var edge_color: Color = Color(0.42, 0.40, 0.62)
@export var lit_color: Color = Color(0.36, 0.40, 0.66)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
@export var faint_color: Color = Color(0.66, 0.66, 0.84)

var is_open: bool = false

var _moved: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if is_open and not _can_open():
		is_open = false
		queue_redraw()


## Before the camera, which would turn.
func _input(event: InputEvent) -> void:
	if is_open and event is InputEventMouseMotion:
		move((event as InputEventMouseMotion).screen_relative)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"emote") and _can_open():
		is_open = true
		_moved = Vector2.ZERO
		queue_redraw()
	elif event.is_action_released(&"emote") and is_open:
		is_open = false
		queue_redraw()
		if chosen() >= 0:
			player.emoted.emit(chosen() as Emote.Kind)


## The mouse moved while it is open.
func move(way: Vector2) -> void:
	_moved = (_moved + way).limit_length(MOST)
	queue_redraw()


## The kind of emote chosen, or -1.
func chosen() -> int:
	if _moved.length() < LEAST:
		return -1
	var best: int = 0
	for i: int in PLACES.size():
		if PLACES[i].dot(_moved) > PLACES[best].dot(_moved):
			best = i
	return best


func _can_open() -> bool:
	return LocalInputSource.is_free(player) and not player.is_downed()


func _draw() -> void:
	if not is_open:
		return
	var middle: Vector2 = (size * 0.5).floor()
	draw_circle(middle, RADIUS, back_color)
	draw_arc(middle, RADIUS, 0.0, TAU, 32, edge_color, 1.0)
	for i: int in PLACES.size():
		var at: Vector2 = middle + PLACES[i] * (RADIUS - 15.0)
		var title: String = Emote.NAMES[i as Emote.Kind]
		if i == chosen():
			var half: Vector2 = Vector2(PixelFont.width_of(title) * 0.5 + 3.0, 7.0).floor()
			draw_rect(Rect2(at - half, half * 2.0), lit_color)
		PixelFont.draw_centered(self, at + Vector2(0.0, 4.0), title, text_color if i == chosen() else faint_color)
	draw_rect(Rect2((middle + _moved * 0.2 - Vector2.ONE).floor(), Vector2.ONE * 2.0), text_color)

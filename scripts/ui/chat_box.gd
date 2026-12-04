class_name ChatBox
extends CanvasLayer
## What friends say to each other, at the lower left (see [Talk]): the last lines for a while, and all that fit
## while one is being typed. Enter (the action "chat") opens the line and sends it, Escape leaves it. While typing
## the keys are the chat's alone, also while down and while watching friends after the end. Only with friends.

const LEFT: float = 8.0
## From the bottom of the screen to the line being typed.
const BOTTOM: float = 92.0
const WIDTH: float = 210.0
## Rows shown while playing and while typing.
const ROWS: int = 6
const ROWS_OPEN: int = 11
## A longer word is broken, or it would run across the screen.
const LONGEST_WORD: int = 30

@export var player: Player
@export var game_over: GameOverScreen
## Seconds a line stays, and then fades.
@export var hold_time: float = 8.0
@export var fade_time: float = 1.0
@export var back_color: Color = Color(0.09, 0.07, 0.16, 0.8)
@export var edge_color: Color = Color(0.42, 0.40, 0.62)
@export var name_color: Color = Color(0.55, 0.85, 1.0)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
## What happened, like someone coming.
@export var note_color: Color = Color(0.66, 0.66, 0.84)

var is_typing: bool = false
var text: String = ""

var _canvas: Control = Control.new()
var _age: float = 0.0


func _ready() -> void:
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)


func _process(delta: float) -> void:
	_age += delta
	if is_typing and Talk.current() == null:
		set_typing(false)
	_canvas.queue_redraw()


## Before everything else that listens to keys.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not is_typing or key == null:
		return
	if key.pressed:
		type(key)
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"chat") and can_open():
		set_typing(true)
		get_viewport().set_input_as_handled()


## Returns true with friends, while no menu is open.
func can_open() -> bool:
	return Talk.current() != null and not is_typing and not player.casting.is_casting and (LocalInputSource.is_free(player) or game_over.is_watching)


## Opens or leaves the line.
func set_typing(typing: bool) -> void:
	is_typing = typing
	text = ""
	var source: LocalInputSource = player.input_source as LocalInputSource
	if source != null:
		source.is_typing = typing


## A key pressed while typing.
func type(key: InputEventKey) -> void:
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if Talk.current() != null:
			Talk.current().say(text)
		set_typing(false)
	elif key.keycode == KEY_ESCAPE:
		set_typing(false)
	elif key.keycode == KEY_BACKSPACE:
		text = text.left(-1)
	elif key.keycode == KEY_V and key.is_command_or_control_pressed():
		text = PixelFont.readable(text + DisplayServer.clipboard_get().strip_edges(), Talk.MAX_TEXT)
	elif key.unicode >= 32:
		text = PixelFont.readable(text + String.chr(key.unicode), Talk.MAX_TEXT)


## How much of a line is seen, from 1 to 0.
func opacity_of(line: Talk.Line) -> float:
	if is_typing:
		return 1.0
	return clampf((line.at + hold_time + fade_time - Talk.current().session.time) / fade_time, 0.0, 1.0)


## A line as it is shown: the name in front, broken into rows.
static func rows_of(line: Talk.Line) -> PackedStringArray:
	var words: PackedStringArray = []
	for word: String in ((line.who + ": " if not line.who.is_empty() else "") + line.text).split(" ", false):
		while word.length() > LONGEST_WORD:
			words.append(word.left(LONGEST_WORD))
			word = word.substr(LONGEST_WORD)
		words.append(word)
	return PixelFont.wrap(" ".join(words), WIDTH)


func _draw_canvas() -> void:
	var talk: Talk = Talk.current()
	if talk == null:
		return
	var baseline: float = _canvas.size.y - BOTTOM
	if is_typing:
		_draw_typed(baseline)
	baseline -= 15.0
	var rows_left: int = ROWS_OPEN if is_typing else ROWS
	for i: int in range(talk.lines.size() - 1, -1, -1):
		var line: Talk.Line = talk.lines[i]
		var rows: PackedStringArray = rows_of(line)
		rows_left -= rows.size()
		if rows_left < 0 or opacity_of(line) <= 0.0:
			return
		for row: int in range(rows.size() - 1, -1, -1):
			_draw_row(line, rows[row], row == 0, Vector2(LEFT, baseline))
			baseline -= PixelFont.LINE


func _draw_row(line: Talk.Line, row: String, is_first: bool, at: Vector2) -> void:
	var alpha: float = opacity_of(line)
	var color: Color = note_color if line.who.is_empty() else text_color
	PixelFont.draw_outlined(_canvas, at, row, Color(color, alpha), Color(TierMark.OUTLINE, alpha))
	if is_first and not line.who.is_empty():
		PixelFont.draw(_canvas, at, row.left(line.who.length() + 1), Color(name_color, alpha))


## The line being typed. Of a long one the end is seen.
func _draw_typed(baseline: float) -> void:
	var box: Rect2 = Rect2(LEFT - 4.0, baseline - 10.0, WIDTH + 8.0, 14.0)
	_canvas.draw_rect(box, back_color)
	_canvas.draw_rect(box, edge_color, false, 1.0)
	var seen: String = text
	while PixelFont.width_of(seen) > WIDTH - 6.0:
		seen = seen.substr(1)
	if text.is_empty():
		PixelFont.draw(_canvas, Vector2(LEFT + 6.0, baseline), "Enter sends, Esc leaves", note_color)
	PixelFont.draw(_canvas, Vector2(LEFT, baseline), seen, text_color)
	if fmod(_age, 1.0) < 0.5:
		_canvas.draw_rect(Rect2(LEFT + PixelFont.width_of(seen) + 1.0, baseline - PixelFont.ASCENT, 1.0, PixelFont.ASCENT + 1.0), text_color)

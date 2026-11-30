class_name NoticeLabel
extends Label
## Short message that fades out. An action in braces, like "Hold {cast} to cast", is drawn as the key
## cap it is bound to (see [CommandArrows]), so the message follows the player's keys.

@export var hold_time: float = 1.2
@export var fade_time: float = 0.5
@export var key_color: Color = Color(0.85, 0.87, 1.0)

var _left: float = 0.0
## The action drawn as a key, and the text around it. Empty for a plain message.
var _key: StringName = &""
var _before: String = ""
var _after: String = ""


func _ready() -> void:
	add_theme_font_override(&"font", PixelFont.font())
	modulate.a = 0.0


## Shows a message.
func notify(message: String) -> void:
	var start: int = message.find("{")
	var end: int = message.find("}", start + 1)
	var has_key: bool = start >= 0 and end > start
	_key = StringName(message.substr(start + 1, end - start - 1)) if has_key else &""
	_before = message.left(start) if has_key else ""
	_after = message.substr(end + 1) if has_key else ""
	# A key cap cannot be part of a label's text, so such a message is drawn by hand.
	text = "" if has_key else message
	_left = hold_time + fade_time
	queue_redraw()


func _draw() -> void:
	if _key.is_empty():
		return
	var outline: Color = get_theme_color(&"font_outline_color")
	var width: float = PixelFont.width_of(_before) + CommandArrows.key_width(_key) + PixelFont.width_of(_after)
	var at: Vector2 = Vector2(floorf((size.x - width) * 0.5), floorf((size.y + PixelFont.ASCENT) * 0.5))
	PixelFont.draw_outlined(self, at, _before, Color.WHITE, outline)
	at.x += PixelFont.width_of(_before)
	at.x += CommandArrows.draw_key(self, _key, at - Vector2(0.0, 3.0), key_color)
	PixelFont.draw_outlined(self, at, _after, Color.WHITE, outline)


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	modulate.a = clampf(_left / fade_time, 0.0, 1.0)

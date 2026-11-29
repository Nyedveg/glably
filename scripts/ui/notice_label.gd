class_name NoticeLabel
extends Label
## Short message that fades out.

@export var hold_time: float = 1.2
@export var fade_time: float = 0.5

var _left: float = 0.0


func _ready() -> void:
	add_theme_font_override(&"font", PixelFont.font())
	modulate.a = 0.0


## Shows a message.
func notify(message: String) -> void:
	text = message
	_left = hold_time + fade_time


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	modulate.a = clampf(_left / fade_time, 0.0, 1.0)

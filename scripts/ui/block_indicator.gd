class_name BlockIndicator
extends Control
## Shows how long a broken block stays unavailable.

@export var back_color: Color = Color(0.12, 0.10, 0.20, 0.75)
@export var fill_color: Color = Color(0.75, 0.78, 0.86)
@export var text_color: Color = Color(1.0, 0.75, 0.7)

var _block: BlockController


## Follows a [BlockController].
func bind(block: BlockController) -> void:
	_block = block


func _process(_delta: float) -> void:
	visible = _block != null and _block.cooldown_left > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var shield: WeaponData = _block.find_shield()
	var total: float = shield.break_cooldown if shield != null else maxf(_block.cooldown_left, 0.01)
	var share: float = clampf(1.0 - _block.cooldown_left / total, 0.0, 1.0)
	draw_rect(Rect2(0.0, size.y - 4.0, size.x, 4.0), back_color)
	draw_rect(Rect2(0.0, size.y - 4.0, size.x * share, 4.0), fill_color)
	var text: String = "Shield broken  %.1f" % _block.cooldown_left
	draw_string_outline(PixelFont.font(), Vector2(0.0, size.y - 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, 3, back_color)
	draw_string(PixelFont.font(), Vector2(0.0, size.y - 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, text_color)

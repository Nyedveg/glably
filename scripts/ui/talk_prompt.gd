class_name TalkPrompt
extends WorldPanelContent
## Beside a door or a merchant: the interact key and what it does there.

const GAP: float = 5.0

## What it is about.
var target: Interactable


func content_size() -> Vector2:
	if target == null:
		return Vector2(20.0, 11.0)
	return Vector2(CommandArrows.key_width(InputActions.INTERACT) + GAP + PixelFont.width_of(target.prompt), 11.0)


func draw_content(corner: Vector2) -> void:
	if target == null:
		return
	var key: float = CommandArrows.draw_key(self, InputActions.INTERACT, corner + Vector2(0.0, 6.0), text_color)
	PixelFont.draw(self, corner + Vector2(key + GAP, 9.0), target.prompt, text_color)

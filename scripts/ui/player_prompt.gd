class_name PlayerPrompt
extends WorldPanelContent
## Beside another player: what can be done with them, and the keys for it.

const LINE: float = 13.0
const GAP: float = 5.0

## Who is looking, and whom it is about.
var player: Player
var other: Player


## Returns each line: the action and its text.
func entries() -> Dictionary[StringName, String]:
	if other != null and other.is_downed():
		return {InputActions.INTERACT: "Hold to help up"}
	var wants_trade: bool = player != null and other != null and player.trading.asked_by == other
	return {InputActions.INTERACT: "Poke", InputActions.TRADE: "Accept trade" if wants_trade else "Trade"}


func content_size() -> Vector2:
	var width: float = 0.0
	for action: StringName in entries():
		width = maxf(width, CommandArrows.key_width(action) + GAP + PixelFont.width_of(entries()[action]))
	return Vector2(width, entries().size() * LINE - 1.0)


func draw_content(corner: Vector2) -> void:
	var y: float = 6.0
	for action: StringName in entries():
		var key: float = CommandArrows.draw_key(self, action, corner + Vector2(0.0, y), text_color)
		PixelFont.draw(self, corner + Vector2(key + GAP, y + 3.0), entries()[action], text_color)
		y += LINE

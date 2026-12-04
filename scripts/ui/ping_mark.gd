class_name PingMark
extends WorldPanelContent
## The plate of a ping: who shows it, and what: an item in the colour of its tier, or an enemy.

const LINE: float = 10.0
const COLOR: Color = Color(0.55, 0.85, 1.0)

var ping: Talk.Ping


## What is shown, or nothing for a spot.
func label() -> String:
	if ping == null or not is_instance_valid(ping.target):
		return ""
	return (ping.target as WorldItem).item.title() if ping.target is WorldItem else (ping.target as Enemy).record_name


func content_size() -> Vector2:
	if ping == null:
		return Vector2.ZERO
	return Vector2(maxf(PixelFont.width_of(ping.who), PixelFont.width_of(label())), 8.0 + (LINE if not label().is_empty() else 0.0))


func plate_edge() -> Color:
	return COLOR


func draw_content(corner: Vector2) -> void:
	PixelFont.draw(self, corner + Vector2(0.0, PixelFont.ASCENT), ping.who, COLOR)
	if not label().is_empty():
		var color: Color = (ping.target as WorldItem).item.color() if ping.target is WorldItem else text_color
		PixelFont.draw(self, corner + Vector2(0.0, PixelFont.ASCENT + LINE), label(), color)

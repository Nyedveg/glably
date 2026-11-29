class_name StatTooltip
extends RefCounted
## Box beside the stats page that tells what a row is made of. Looks like an item card.

const WIDTH: float = ItemCardView.WIDTH
const PADDING: float = ItemCardView.PADDING
const LINE: float = ItemCardView.LINE


## Draws a tooltip with its upper left corner at a point.
static func draw(canvas: CanvasItem, tip: CharacterSheet.Tip, corner: Vector2) -> void:
	ItemCardView.box(canvas, Rect2(corner, Vector2(WIDTH, height_of(tip))), ItemCardView.BACK, ItemCardView.LINE_COLOR, 4)
	_layout(canvas, tip, corner)


static func height_of(tip: CharacterSheet.Tip) -> float:
	return _layout(null, tip, Vector2.ZERO)


## Draws if there is a canvas. Returns the height used.
static func _layout(canvas: CanvasItem, tip: CharacterSheet.Tip, corner: Vector2) -> float:
	var y: float = PADDING
	if canvas != null:
		PixelFont.draw(canvas, corner + Vector2(PADDING, y + 8.0), tip.title, ItemCardView.HEADING)
	y += LINE + 2.0
	for part: CharacterSheet.Part in tip.parts:
		if part.is_total:
			if canvas != null:
				canvas.draw_rect(Rect2(corner + Vector2(PADDING, y + 1.0), Vector2(WIDTH - PADDING * 2.0, 1.0)), ItemCardView.LINE_COLOR)
			y += 3.0
		if canvas != null:
			var color: Color = ItemCardView.TEXT if part.is_total else ItemCardView.LABEL
			PixelFont.draw(canvas, corner + Vector2(PADDING, y + 8.0), part.label, color)
			PixelFont.draw_right(canvas, corner + Vector2(WIDTH - PADDING, y + 8.0), part.value, ItemCardView.TEXT)
		y += LINE
	if not tip.text.is_empty():
		y = ItemCardView.paragraph(canvas, tip.text, corner, y + 3.0, ItemCardView.FAINT)
	return y + PADDING

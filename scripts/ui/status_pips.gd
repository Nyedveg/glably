class_name StatusPips
extends RefCounted
## Draws the statuses something carries as small pictures in a row, each with a line under it that
## runs out with its time. Above health bars in the world. Only reads.

## A picture with a frame of one pixel.
const SIZE: float = 9.0
const GAP: float = 2.0
## The line under a picture.
const LINE: float = 2.0
const GOOD: Color = Color(0.70, 0.95, 0.55)
const BAD: Color = Color(1.0, 0.55, 0.50)
const BACK: Color = Color(0.09, 0.07, 0.16)


## Returns the picture of a status, or the plain mark.
static func icon_of(status: StatusData) -> StringName:
	return status.icon if not status.icon.is_empty() else &"gear"


## Returns the width of a row of this many.
static func width_of(count: int) -> float:
	return maxf(count * (SIZE + GAP) - GAP, 0.0)


## Returns the height of a row.
static func height() -> float:
	return SIZE + 1.0 + LINE


## Draws the statuses in a row whose middle is [param top]. Nothing for none.
static func draw(canvas: CanvasItem, running: Array[Statuses.Running], top: Vector2) -> void:
	var x: float = floorf(top.x - width_of(running.size()) * 0.5)
	for entry: Statuses.Running in running:
		var color: Color = GOOD if entry.status.is_good else BAD
		var box: Rect2 = Rect2(Vector2(x, top.y), Vector2.ONE * SIZE)
		canvas.draw_rect(box, BACK)
		canvas.draw_rect(box.grow(-0.5), color, false, 1.0)
		StatIcon.draw_in(canvas, icon_of(entry.status), box.position + Vector2.ONE, color)
		var line: Rect2 = Rect2(Vector2(x, box.end.y + 1.0), Vector2(SIZE, LINE))
		canvas.draw_rect(line, BACK)
		var share: float = clampf(entry.time_left / maxf(entry.duration, 0.01), 0.0, 1.0)
		canvas.draw_rect(Rect2(line.position, Vector2(ceilf(SIZE * share), LINE)), color)
		if entry.stacks > 1:
			PixelFont.draw_outlined(canvas, Vector2(box.end.x - PixelFont.width_of(str(entry.stacks)) + 1.0, box.end.y), str(entry.stacks), Color.WHITE, BACK)
		x += SIZE + GAP

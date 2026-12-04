class_name ItemFrame
extends RefCounted
## Draws what is around an item and its name. The colour is the tier; the shape is the kind of gear:
## a plain frame, a wobbling one for relics, or two strands twisting round it for legendary items
## and for set pieces, which also have one dot per piece of the set at the top.

const DOT_RADIUS: float = 1.5
const DOT_STEP: float = 4.5
const EMPTY_DOT: Color = Color(0.10, 0.09, 0.18)
## Distance between the points of a wobbling frame.
const WOBBLE_STEP: float = 4.0
const WOBBLE_HEIGHT: float = 1.0
const WOBBLE_SPEED: float = 4.0
## How tightly the strands of a legendary item's frame twist, how far they swing out and how fast they run.
const SWIRL_STEP: float = 2.0
const SWIRL_TURNS: float = 0.6
const SWIRL_HEIGHT: float = 1.2
const SWIRL_SPEED: float = 5.0
const PLATE_PADDING: float = 2.0
const PLATE_TEXT: Color = Color(0.08, 0.07, 0.15)


## Draws the frame of an item. [param worn] is how many pieces of its set are worn.
static func draw(canvas: CanvasItem, rect: Rect2, item: ItemInstance, worn: int, alpha: float) -> void:
	var color: Color = Color(item.color(), alpha)
	match item.data.category:
		ItemData.Category.RELIC:
			canvas.draw_polyline(wobbling(rect, Time.get_ticks_msec() / 1000.0), color, 1.5)
		ItemData.Category.LEGENDARY:
			_draw_swirl(canvas, rect, color, alpha)
		ItemData.Category.SET:
			_draw_swirl(canvas, rect, color, alpha)
			var item_set: ItemSet = ItemSetRegistry.find_for(item.data.id)
			if item_set != null:
				_draw_dots(canvas, rect, item_set.pieces.size(), worn, color)
		_:
			_draw_plain(canvas, rect, color)


## Returns true if its frame moves, so whoever draws it must draw it again and again.
static func moves(item: ItemInstance) -> bool:
	return item.data.category != ItemData.Category.REGULAR


## Draws the name of an item, on a plate for relics. Returns the width used.
static func draw_name(canvas: CanvasItem, item: ItemInstance, baseline: Vector2) -> float:
	return draw_text(canvas, item, item.title(), baseline)


## Draws a part of a name. Returns the width used.
static func draw_text(canvas: CanvasItem, item: ItemInstance, text: String, baseline: Vector2) -> float:
	var width: float = PixelFont.width_of(text)
	if item.data.category != ItemData.Category.RELIC:
		PixelFont.draw(canvas, baseline, text, item.color())
		return width
	width += PLATE_PADDING * 2.0 - 1.0
	var plate: Vector2 = (baseline - Vector2(0.0, PixelFont.ASCENT + 2.0)).floor()
	canvas.draw_rect(Rect2(plate, Vector2(width, PixelFont.ASCENT + PixelFont.DESCENT + 2.0)), item.color())
	PixelFont.draw(canvas, baseline + Vector2(PLATE_PADDING, 0.0), text, PLATE_TEXT)
	return width


## Width of a name, with its plate.
static func name_width(item: ItemInstance) -> float:
	var width: float = PixelFont.width_of(item.title())
	return width + PLATE_PADDING * 2.0 - 1.0 if item.data.category == ItemData.Category.RELIC else width


## Closed outline that swings in and out along the edge, a strand of a twisted rope running round;
## [param phase] PI gives the other strand.
static func swirling(rect: Rect2, time: float, phase: float) -> PackedVector2Array:
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var points: PackedVector2Array = []
	var along: float = 0.0
	for i: int in 4:
		var from: Vector2 = corners[i]
		var to: Vector2 = corners[(i + 1) % 4]
		var out: Vector2 = (to - from).normalized().orthogonal() * -1.0
		var steps: int = maxi(1, ceili(from.distance_to(to) / SWIRL_STEP))
		for j: int in steps:
			var point: Vector2 = from.lerp(to, float(j) / steps)
			points.append(point + out * sin(along * SWIRL_TURNS - time * SWIRL_SPEED + phase) * SWIRL_HEIGHT)
			along += from.distance_to(to) / steps
	points.append(points[0])
	return points


## Closed outline that wobbles like slime.
static func wobbling(rect: Rect2, time: float) -> PackedVector2Array:
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var points: PackedVector2Array = []
	for i: int in 4:
		var from: Vector2 = corners[i]
		var to: Vector2 = corners[(i + 1) % 4]
		var outward: Vector2 = -(to - from).orthogonal().normalized()
		var count: int = maxi(int(from.distance_to(to) / WOBBLE_STEP), 1)
		for j: int in count:
			var phase: float = points.size() * 1.9 + time * WOBBLE_SPEED
			points.append(from.lerp(to, float(j) / count) + outward * sin(phase) * WOBBLE_HEIGHT)
	points.append(points[0])
	return points


## Middles of the dots on the upper edge, one per piece of a set.
static func dots(rect: Rect2, count: int) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var left: float = rect.get_center().x - (count - 1) * DOT_STEP * 0.5
	for i: int in count:
		points.append(Vector2(left + i * DOT_STEP, rect.position.y))
	return points


static func _draw_dots(canvas: CanvasItem, rect: Rect2, count: int, worn: int, color: Color) -> void:
	var points: PackedVector2Array = dots(rect, count)
	for i: int in points.size():
		canvas.draw_circle(points[i], DOT_RADIUS + 0.5, color)
		if i >= worn:
			canvas.draw_circle(points[i], DOT_RADIUS - 0.5, Color(EMPTY_DOT, color.a))


static func _draw_swirl(canvas: CanvasItem, rect: Rect2, color: Color, alpha: float) -> void:
	var time: float = Time.get_ticks_msec() / 1000.0
	canvas.draw_polyline(swirling(rect, time, 0.0), Color(color.lightened(0.45), alpha), 1.0)
	canvas.draw_polyline(swirling(rect, time, PI), color, 1.0)


static func _draw_plain(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = color
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	canvas.draw_style_box(style, rect)

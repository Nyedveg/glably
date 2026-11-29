class_name TierMark
extends RefCounted
## Draws the tier of an item: a letter, a hollow triangle or square, or the Void symbol, with a plus
## where it has one. Used wherever a tier is shown.

const OUTLINE: Color = Color(0.08, 0.07, 0.15)
const PLUS_SIZE: float = 0.42
const GAP: float = 1.0
## The Void symbol is a hollow square whose sides have slid apart, with a core in the middle that
## looks around. Too small for lines, so it is drawn pixel by pixel. Now and then it snaps into
## another of these.
const VOID_FRAMES: Array[String] = [
	".####.#......##.....##..#..##.....##......#.####.",
	".####.#......##...#.##.....##.....##......#.####.",
	"#.####.#......#.....##.....##.#...#......#.####.#",
]
const VOID_PIXELS: int = 7
## Milliseconds between two frames.
const VOID_PERIOD: int = 420


## Draws the mark of a tier, starting at its left middle. Returns the width used.
static func draw(canvas: CanvasItem, quality: ItemQuality, left_middle: Vector2, size: float, color: Color, outline: Color = OUTLINE) -> float:
	var width: float = symbol_width(quality, size)
	var center: Vector2 = left_middle + Vector2(width * 0.5, 0.0)
	match quality.symbol:
		ItemQuality.Symbol.LETTER:
			_draw_letters(canvas, quality.label, left_middle, size, color, outline)
		ItemQuality.Symbol.TRIANGLE:
			_draw_shape(canvas, triangle(center, size), color, outline)
		ItemQuality.Symbol.SQUARE:
			_draw_shape(canvas, square(center, size), color, outline)
		ItemQuality.Symbol.VOID:
			_draw_void(canvas, center, size, color, outline)
	if quality.has_plus:
		_draw_plus(canvas, left_middle + Vector2(width + GAP + size * PLUS_SIZE * 0.5, -size * 0.18), size * PLUS_SIZE * 0.5, color, outline)
	return width_of(quality, size)


## Width of a whole mark.
static func width_of(quality: ItemQuality, size: float) -> float:
	return symbol_width(quality, size) + (GAP + size * PLUS_SIZE if quality.has_plus else 0.0)


## Width without the plus.
static func symbol_width(quality: ItemQuality, size: float) -> float:
	if quality.symbol == ItemQuality.Symbol.LETTER:
		return _font().get_string_size(quality.label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size(size)).x
	return size


## Size of the letters.
static func font_size(size: float) -> int:
	return PixelFont.SIZE * 2 if size >= 12.0 else PixelFont.SIZE


## Closed outline of the triangle.
static func triangle(center: Vector2, size: float) -> PackedVector2Array:
	var half: float = size * 0.5
	return [center + Vector2(0.0, -half), center + Vector2(half, half), center + Vector2(-half, half), center + Vector2(0.0, -half)]


## Closed outline of the square.
static func square(center: Vector2, size: float) -> PackedVector2Array:
	var half: float = size * 0.42
	return [center + Vector2(-half, -half), center + Vector2(half, -half), center + Vector2(half, half), center + Vector2(-half, half), center + Vector2(-half, -half)]


## Filled pixels of the Void symbol at a moment, from its upper left corner.
static func void_pixels(time_ms: int) -> Array[Vector2i]:
	@warning_ignore("integer_division")
	var frame: String = VOID_FRAMES[(time_ms / VOID_PERIOD) % VOID_FRAMES.size()]
	var pixels: Array[Vector2i] = []
	for i: int in frame.length():
		if frame[i] == "#":
			@warning_ignore("integer_division")
			pixels.append(Vector2i(i % VOID_PIXELS, i / VOID_PIXELS))
	return pixels


static func _draw_void(canvas: CanvasItem, center: Vector2, size: float, color: Color, outline: Color) -> void:
	var pixel: float = maxf(floorf(size / VOID_PIXELS), 1.0)
	var corner: Vector2 = (center - Vector2.ONE * VOID_PIXELS * pixel * 0.5).floor()
	if outline.a > 0.0:
		canvas.draw_rect(Rect2(corner, Vector2.ONE * VOID_PIXELS * pixel).grow(1.0), outline)
	for at: Vector2i in void_pixels(Time.get_ticks_msec()):
		canvas.draw_rect(Rect2(corner + Vector2(at) * pixel, Vector2.ONE * pixel), color)


static func _draw_shape(canvas: CanvasItem, points: PackedVector2Array, color: Color, outline: Color) -> void:
	if outline.a > 0.0:
		canvas.draw_polyline(points, outline, 3.0)
	canvas.draw_polyline(points, color, 1.0)


static func _draw_letters(canvas: CanvasItem, text: String, left_middle: Vector2, size: float, color: Color, outline: Color) -> void:
	var baseline: Vector2 = (left_middle + Vector2(0.0, PixelFont.ASCENT * 0.5 * font_size(size) / PixelFont.SIZE)).ceil()
	if outline.a > 0.0:
		canvas.draw_string_outline(_font(), baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size(size), 3, outline)
	canvas.draw_string(_font(), baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size(size), color)


static func _draw_plus(canvas: CanvasItem, center: Vector2, half: float, color: Color, outline: Color) -> void:
	for part: Array in [[outline, 3.0], [color, 1.0]]:
		var ink: Color = part[0]
		var width: float = part[1]
		if ink.a > 0.0:
			canvas.draw_line(center - Vector2(half, 0.0), center + Vector2(half, 0.0), ink, width)
			canvas.draw_line(center - Vector2(0.0, half), center + Vector2(0.0, half), ink, width)


static func _font() -> Font:
	return PixelFont.font()

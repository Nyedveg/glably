class_name MouseCursor
extends RefCounted
## The mouse pointer: a classic arrow, larger than the system's, with a shadow. Drawn in code; there are
## no image files.

## "#" outline, "o" fill, "." nothing. The tip is the top left corner.
const ARROW: PackedStringArray = [
	"#...........",
	"##..........",
	"#o#.........",
	"#oo#........",
	"#ooo#.......",
	"#oooo#......",
	"#ooooo#.....",
	"#oooooo#....",
	"#ooooooo#...",
	"#oooooooo#..",
	"#ooooooooo#.",
	"#oooooo#####",
	"#ooo#oo#....",
	"#oo##oo#....",
	"#o#..#oo#...",
	"##...#oo#...",
	"#.....#oo#..",
	"......#oo#..",
	".......##...",
]
const OUTLINE: Color = Color(0.05, 0.04, 0.10)
const FILL: Color = Color(1.0, 1.0, 1.0)
const SHADOW: Color = Color(0.0, 0.0, 0.06, 0.45)
## Where the shadow falls, in pixels of [constant ARROW].
const SHADOW_OFFSET: Vector2i = Vector2i(1, 1)


## Puts it on, sized for a window of this height.
static func apply(window_height: int) -> void:
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(image(scale_for(window_height))), Input.CURSOR_ARROW, Vector2.ZERO)


## Screen pixels per pixel of the arrow: at least twice the system's size, more on large windows.
static func scale_for(window_height: int) -> int:
	return maxi(2, roundi(window_height / 540.0))


## The picture at a whole-number scale: the shadow first, the arrow over it.
static func image(scale: int) -> Image:
	var size: Vector2i = (Vector2i(ARROW[0].length(), ARROW.size()) + SHADOW_OFFSET) * scale
	var picture: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for is_arrow: bool in [false, true]:
		for y: int in ARROW.size():
			for x: int in ARROW[y].length():
				var mark: String = ARROW[y][x]
				if mark == ".":
					continue
				var color: Color = (OUTLINE if mark == "#" else FILL) if is_arrow else SHADOW
				var at: Vector2i = (Vector2i(x, y) + (Vector2i.ZERO if is_arrow else SHADOW_OFFSET)) * scale
				picture.fill_rect(Rect2i(at, Vector2i.ONE * scale), color)
	return picture

class_name TitleLogo
extends Control
## The game's name in bubbly pixel letters, in the icon's colours: a dark blue outline without corners, a
## light blue body that darkens at its feet, a pale top edge and a white shine. The letters bob one after
## another and land with a squash, at [PoseClock]'s 12 poses a second.

## G, L, A, B, L, Y: rows from the top, "#" for the body.
const LETTERS: Array[String] = [
	".####.|##..##|##....|##.###|##..##|##..##|.####.",
	"##...|##...|##...|##...|##...|##...|#####",
	".####.|##..##|##..##|######|##..##|##..##|##..##",
	"#####.|##..##|##..##|#####.|##..##|##..##|#####.",
	"##...|##...|##...|##...|##...|##...|#####",
	"##..##|##..##|##..##|.####.|..##..|..##..|..##..",
]
const ROWS: int = 7
## The icon's colours.
const OUTLINE: Color = Color("24508f")
const BODY: Color = Color("7cc4ff")
const SHADE: Color = Color("4f9be6")
const LIGHT: Color = Color("d4ecff")
const SHINE: Color = Color.WHITE

## Screen pixels to a pixel of the letters.
@export var pixel: int = 5
## Screen pixels a letter rises at most.
@export var bob: float = 6.0
## Seconds of one bob.
@export var period: float = 1.4
## How far behind its left neighbour a letter bobs, in radians.
@export var lag: float = 0.6

var _time: float = 0.0
var _gathered: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = logo_size()


## Width and height on the screen, with room above for the bob.
func logo_size() -> Vector2:
	var columns: int = 1
	for letter: String in LETTERS:
		columns += letter.get_slice("|", 0).length() + 1
	return Vector2(columns * pixel, (ROWS + 2) * pixel + ceilf(bob))


func _process(delta: float) -> void:
	_gathered += delta
	if PoseClock.advance(delta):
		_time += _gathered
		_gathered = 0.0
		queue_redraw()


func _draw() -> void:
	var column: int = 1
	for i: int in LETTERS.size():
		var rows: PackedStringArray = LETTERS[i].split("|")
		var wave: float = sin(_time * TAU / period - i * lag)
		var lift: float = roundf(bob * maxf(wave, 0.0))
		# Landing: a pixel shorter for a pose or two.
		var tall: int = pixel - 1 if wave < -0.8 else pixel
		_draw_letter(rows, (column - 1) * pixel, size.y - lift, tall)
		column += rows[0].length() + 1


## One letter with its outline, its left outline at [param left] and its foot at [param foot].
func _draw_letter(rows: PackedStringArray, left: float, foot: float, tall: int) -> void:
	var wide: int = rows[0].length()
	var shine: int = rows[1].find("#")
	for y: int in range(-1, ROWS + 1):
		for x: int in range(-1, wide + 1):
			var shown: Color = _color_of(rows, x, y, shine)
			if shown.a > 0.0:
				draw_rect(Rect2(left + (x + 1) * pixel, foot - (ROWS + 1 - y) * tall, pixel, tall), shown)


func _color_of(rows: PackedStringArray, x: int, y: int, shine: int) -> Color:
	if not _is_body(rows, x, y):
		var edge: bool = _is_body(rows, x - 1, y) or _is_body(rows, x + 1, y) or _is_body(rows, x, y - 1) \
			or _is_body(rows, x, y + 1)
		return OUTLINE if edge else Color.TRANSPARENT
	if y == 1 and x == shine:
		return SHINE
	if y >= ROWS - 2 or not _is_body(rows, x, y + 1):
		return SHADE
	if not _is_body(rows, x, y - 1):
		return LIGHT
	return BODY


func _is_body(rows: PackedStringArray, x: int, y: int) -> bool:
	return y >= 0 and y < rows.size() and x >= 0 and x < rows[y].length() and rows[y][x] == "#"

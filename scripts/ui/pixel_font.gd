class_name PixelFont
extends RefCounted
## The font of the whole interface, built from the drawings below. Sharp at 640 x 360, where
## ordinary fonts are blurred. Every size below 16 is drawn as it is, 16 and more twice as large.

## Height of capital letters, and what reaches below the line.
const ASCENT: int = 7
const DESCENT: int = 2
## The size the glyphs are drawn at.
const SIZE: int = 8
## From one line to the next.
const LINE: int = 10
const SPACE_WIDTH: int = 3

## Rows from the top, one glyph each. Rows beyond [constant ASCENT] are below the line.
const GLYPHS: Dictionary[String, String] = {
	"A": ".##.|#..#|#..#|####|#..#|#..#|#..#",
	"B": "###.|#..#|#..#|###.|#..#|#..#|###.",
	"C": ".##.|#..#|#...|#...|#...|#..#|.##.",
	"D": "###.|#..#|#..#|#..#|#..#|#..#|###.",
	"E": "####|#...|#...|###.|#...|#...|####",
	"F": "####|#...|#...|###.|#...|#...|#...",
	"G": ".##.|#..#|#...|#.##|#..#|#..#|.##.",
	"H": "#..#|#..#|#..#|####|#..#|#..#|#..#",
	"I": "###|.#.|.#.|.#.|.#.|.#.|###",
	"J": "..##|...#|...#|...#|...#|#..#|.##.",
	"K": "#..#|#..#|#.#.|##..|#.#.|#..#|#..#",
	"L": "#...|#...|#...|#...|#...|#...|####",
	"M": "#...#|##.##|#.#.#|#.#.#|#...#|#...#|#...#",
	"N": "#..#|##.#|##.#|#.##|#.##|#..#|#..#",
	"O": ".##.|#..#|#..#|#..#|#..#|#..#|.##.",
	"P": "###.|#..#|#..#|###.|#...|#...|#...",
	"Q": ".##.|#..#|#..#|#..#|#..#|#.##|.###",
	"R": "###.|#..#|#..#|###.|#.#.|#..#|#..#",
	"S": ".###|#...|#...|.##.|...#|...#|###.",
	"T": "#####|..#..|..#..|..#..|..#..|..#..|..#..",
	"U": "#..#|#..#|#..#|#..#|#..#|#..#|.##.",
	"V": "#...#|#...#|#...#|#...#|.#.#.|.#.#.|..#..",
	"W": "#...#|#...#|#...#|#.#.#|#.#.#|##.##|#...#",
	"X": "#...#|#...#|.#.#.|..#..|.#.#.|#...#|#...#",
	"Y": "#...#|#...#|.#.#.|..#..|..#..|..#..|..#..",
	"Z": "####|...#|...#|..#.|.#..|#...|####",
	"a": "....|....|.##.|...#|.###|#..#|.###",
	"b": "#...|#...|###.|#..#|#..#|#..#|###.",
	"c": "...|...|.##|#..|#..|#..|.##",
	"d": "...#|...#|.###|#..#|#..#|#..#|.###",
	"e": "....|....|.##.|#..#|####|#...|.###",
	"f": ".##|.#.|###|.#.|.#.|.#.|.#.",
	"g": "....|....|.###|#..#|#..#|#..#|.###|...#|.##.",
	"h": "#...|#...|###.|#..#|#..#|#..#|#..#",
	"i": "#|.|#|#|#|#|#",
	"j": ".#|..|.#|.#|.#|.#|.#|.#|#.",
	"k": "#...|#...|#..#|#.#.|##..|#.#.|#..#",
	"l": "#.|#.|#.|#.|#.|#.|.#",
	"m": ".....|.....|##.#.|#.#.#|#.#.#|#.#.#|#.#.#",
	"n": "....|....|###.|#..#|#..#|#..#|#..#",
	"o": "....|....|.##.|#..#|#..#|#..#|.##.",
	"p": "....|....|###.|#..#|#..#|#..#|###.|#...|#...",
	"q": "....|....|.###|#..#|#..#|#..#|.###|...#|...#",
	"r": "...|...|#.#|##.|#..|#..|#..",
	"s": "....|....|.###|#...|.##.|...#|###.",
	"t": ".#.|.#.|###|.#.|.#.|.#.|..#",
	"u": "....|....|#..#|#..#|#..#|#..#|.###",
	"v": "...|...|#.#|#.#|#.#|#.#|.#.",
	"w": ".....|.....|#...#|#.#.#|#.#.#|#.#.#|.#.#.",
	"x": "...|...|#.#|#.#|.#.|#.#|#.#",
	"y": "....|....|#..#|#..#|#..#|#..#|.###|...#|.##.",
	"z": "....|....|####|..#.|.#..|#...|####",
	"š": "#..#|.##.|.###|#...|.##.|...#|###.",
	"Š": "#..#|.##.|.###|#...|.##.|...#|###.",
	"0": ".##.|#..#|#..#|#..#|#..#|#..#|.##.",
	"1": "..#.|.##.|..#.|..#.|..#.|..#.|.###",
	"2": ".##.|#..#|...#|..#.|.#..|#...|####",
	"3": "###.|...#|...#|.##.|...#|...#|###.",
	"4": "#..#|#..#|#..#|####|...#|...#|...#",
	"5": "####|#...|###.|...#|...#|#..#|.##.",
	"6": ".##.|#...|#...|###.|#..#|#..#|.##.",
	"7": "####|...#|...#|..#.|..#.|.#..|.#..",
	"8": ".##.|#..#|#..#|.##.|#..#|#..#|.##.",
	"9": ".##.|#..#|#..#|.###|...#|...#|.##.",
	".": ".|.|.|.|.|.|#",
	",": "..|..|..|..|..|..|.#|#.",
	":": ".|.|#|.|.|.|#",
	";": "..|..|.#|..|..|..|.#|#.",
	"!": "#|#|#|#|#|.|#",
	"?": ".##.|#..#|...#|..#.|..#.|....|..#.",
	"'": "#|#|.|.|.|.|.",
	"\"": "#.#|#.#|...|...|...|...|...",
	"(": ".#|#.|#.|#.|#.|#.|.#",
	")": "#.|.#|.#|.#|.#|.#|#.",
	"[": "##|#.|#.|#.|#.|#.|##",
	"]": "##|.#|.#|.#|.#|.#|##",
	"{": ".##|.#.|.#.|#..|.#.|.#.|.##",
	"}": "##.|.#.|.#.|..#|.#.|.#.|##.",
	"<": "...|..#|.#.|#..|.#.|..#|...",
	">": "...|#..|.#.|..#|.#.|#..|...",
	"+": "...|...|.#.|###|.#.|...|...",
	"-": "...|...|...|###|...|...|...",
	"=": "...|...|###|...|###|...|...",
	"*": "...|#.#|.#.|#.#|...|...|...",
	"/": "..#|..#|.#.|.#.|.#.|#..|#..",
	"\\": "#..|#..|.#.|.#.|.#.|..#|..#",
	"|": "#|#|#|#|#|#|#|#|#",
	"_": "....|....|....|....|....|....|####",
	"#": ".#.#.|.#.#.|#####|.#.#.|#####|.#.#.|.#.#.",
	"%": "##..#|##..#|...#.|..#..|.#...|#..##|#..##",
	"&": ".##..|#..#.|#.#..|.#...|#.#.#|#..#.|.##.#",
	"@": ".###.|#...#|#.###|#.#.#|#.###|#....|.###.",
	"$": "..#..|.####|#.#..|.###.|..#.#|####.|..#..",
	"^": ".#.|#.#|...|...|...|...|...",
	"~": ".....|.....|.#..#|#.##.|.....|.....|.....",
	"`": "#.|.#|..|..|..|..|..",
	"×": "...|...|#.#|.#.|#.#|...|...",
	"•": "...|...|...|.#.|###|.#.|...",
	"–": "....|....|....|####|....|....|....",
	"’": ".#|#.|..|..|..|..|..",
	"…": ".....|.....|.....|.....|.....|.....|#.#.#",
	"°": ".#.|#.#|.#.|...|...|...|...",
	"Ω": ".###.|#...#|#...#|#...#|.#.#.|.#.#.|##.##",
	"Ψ": "#.#.#|#.#.#|#.#.#|.###.|..#..|..#..|..#..",
}

static var _font: FontFile


## Returns the font.
static func font() -> FontFile:
	if _font == null:
		_font = _build()
	return _font


## Width of a text.
static func width_of(text: String, size: int = SIZE) -> float:
	return font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x


## A text with only the letters this font has, and at most [param most] of them.
static func readable(text: String, most: int) -> String:
	var kept: String = ""
	for letter: String in text:
		if (letter == " " or GLYPHS.has(letter)) and kept.length() < most:
			kept += letter
	return kept


## Breaks a text into lines of at most this width.
static func wrap(text: String, width: float, size: int = SIZE) -> PackedStringArray:
	var lines: PackedStringArray = []
	for paragraph: String in text.split("\n"):
		var line: String = ""
		for word: String in paragraph.split(" ", false):
			var longer: String = word if line.is_empty() else line + " " + word
			if not line.is_empty() and width_of(longer, size) > width:
				lines.append(line)
				line = word
			else:
				line = longer
		lines.append(line)
	return lines


## Draws a text from its baseline.
static func draw(canvas: CanvasItem, baseline: Vector2, text: String, color: Color, size: int = SIZE) -> void:
	canvas.draw_string(font(), baseline.floor(), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


## Draws a text with a dark line around it.
static func draw_outlined(canvas: CanvasItem, baseline: Vector2, text: String, color: Color, outline: Color, size: int = SIZE) -> void:
	canvas.draw_string_outline(font(), baseline.floor(), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 1, outline)
	draw(canvas, baseline, text, color, size)


## Draws a text that ends at a point.
static func draw_right(canvas: CanvasItem, end: Vector2, text: String, color: Color, size: int = SIZE) -> void:
	draw(canvas, end - Vector2(width_of(text, size), 0.0), text, color, size)


## Draws a text around a point of its baseline.
static func draw_centered(canvas: CanvasItem, middle: Vector2, text: String, color: Color, size: int = SIZE) -> void:
	draw(canvas, middle - Vector2(width_of(text, size) * 0.5, 0.0), text, color, size)


static func _build() -> FontFile:
	var built: FontFile = FontFile.new()
	built.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	built.fixed_size = SIZE
	built.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	built.allow_system_fallback = false
	# The plain glyphs and the ones with a line around them.
	for outline: int in [0, 1]:
		_add_glyphs(built, outline)
	built.set_cache_ascent(0, SIZE, ASCENT)
	built.set_cache_descent(0, SIZE, DESCENT)
	return built


static func _add_glyphs(built: FontFile, outline: int) -> void:
	var cell: Vector2i = Vector2i(9, ASCENT + DESCENT + 2)
	var columns: int = 16
	@warning_ignore("integer_division")
	var atlas: Image = Image.create_empty(columns * cell.x, (GLYPHS.size() / columns + 1) * cell.y, false, Image.FORMAT_LA8)
	# White everywhere, so that only the alpha differs.
	atlas.fill(Color(1.0, 1.0, 1.0, 0.0))
	var cache: Vector2i = Vector2i(SIZE, outline)
	var index: int = 0
	for letter: String in GLYPHS:
		@warning_ignore("integer_division")
		var corner: Vector2i = Vector2i(index % columns, index / columns) * cell
		index += 1
		var rows: PackedStringArray = GLYPHS[letter].split("|")
		for y: int in rows.size():
			for x: int in rows[y].length():
				if rows[y][x] == "#":
					_fill(atlas, corner + Vector2i(x + 1, y + 1), outline)
		var code: int = letter.unicode_at(0)
		var area: Vector2i = Vector2i(rows[0].length() + 2, rows.size() + 2)
		built.set_glyph_texture_idx(0, cache, code, 0)
		built.set_glyph_uv_rect(0, cache, code, Rect2(corner, area))
		built.set_glyph_size(0, cache, code, area)
		built.set_glyph_offset(0, cache, code, Vector2(-1, -ASCENT - 1))
		built.set_glyph_advance(0, SIZE, code, Vector2(rows[0].length() + 1, 0))
	var space: int = " ".unicode_at(0)
	built.set_glyph_texture_idx(0, cache, space, -1)
	built.set_glyph_advance(0, SIZE, space, Vector2(SPACE_WIDTH, 0))
	built.set_texture_image(0, cache, 0, atlas)


static func _fill(atlas: Image, at: Vector2i, outline: int) -> void:
	for y: int in range(-outline, outline + 1):
		for x: int in range(-outline, outline + 1):
			atlas.set_pixelv(at + Vector2i(x, y), Color.WHITE)

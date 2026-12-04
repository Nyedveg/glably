class_name LetterModel
extends RefCounted
## The model of a letter (the Blacksmith's scrap): the letter itself, cut from metal in the pixels of
## [PixelFont], one box a pixel. Tiers drawn as shapes get their shape.

## One pixel of the letter, and how thick it is cut.
const PIXEL: float = 0.035
const DEPTH: float = 0.035
## The tiers that are not letters, by the character that stands for each, in the same rows as the font's.
const SHAPES: Dictionary[String, String] = {
	"▲": "..#..|..#..|.#.#.|.#.#.|#...#|#...#|#####",
	"■": "#####|#...#|#...#|#...#|#...#|#...#|#####",
	"●": ".###.|#...#|#...#|#...#|#...#|#...#|.###.",
}
const SHAPE_OF: Dictionary[ItemQuality.Symbol, String] = {
	ItemQuality.Symbol.TRIANGLE: "▲", ItemQuality.Symbol.SQUARE: "■", ItemQuality.Symbol.VOID: "●",
}


## What a tier's letter shows: its label for letters ("SS"), else its shape with a plus behind it if it has one.
static func glyph_of(quality: ItemQuality) -> String:
	if quality.symbol == ItemQuality.Symbol.LETTER:
		return quality.label
	return SHAPE_OF[quality.symbol] + ("+" if quality.has_plus else "")


## Cuts [param text] into [param parent], standing upright and facing +Z, centred on its origin.
static func cut(parent: Node3D, text: String, material: Material) -> void:
	var pixels: Array[Vector2i] = []
	var left: int = 0
	for character: String in text:
		var rows: PackedStringArray = _rows_of(character)
		var width: int = 0
		for y: int in rows.size():
			width = maxi(width, rows[y].length())
			for x: int in rows[y].length():
				if rows[y][x] == "#":
					pixels.append(Vector2i(left + x, y))
		left += width + 1
	if pixels.is_empty():
		return
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(PIXEL, PIXEL, DEPTH)
	box.material = material
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box
	multimesh.instance_count = pixels.size()
	var middle: Vector2 = Vector2(left - 2, 6) * 0.5
	for i: int in pixels.size():
		var at: Vector2 = (Vector2(pixels[i]) - middle) * PIXEL
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at.x, -at.y, 0.0)))
	var letter: MultiMeshInstance3D = MultiMeshInstance3D.new()
	letter.name = "Letter"
	letter.multimesh = multimesh
	parent.add_child(letter)


## The rows of a character: a tier's shape, or the font's.
static func _rows_of(character: String) -> PackedStringArray:
	return (SHAPES.get(character, PixelFont.GLYPHS.get(character, "")) as String).split("|")

class_name StatIcon
extends RefCounted
## Small pixel pictures of stats, attributes, kinds of damage and equipment slots. The same picture
## and colour stand for the same thing everywhere.

const PIXELS: int = 7

const HEALTH: Color = Color(0.98, 0.45, 0.52)
const ARMOR: Color = Color(0.70, 0.80, 0.94)
const GLOOP: Color = Color(0.52, 0.86, 0.36)
const DEFENCE: Color = Color(0.62, 0.70, 0.98)
const MOVEMENT: Color = Color(0.50, 0.86, 0.96)
const OFFENCE: Color = Color(1.0, 0.72, 0.46)
const LOOT: Color = Color(0.93, 0.66, 0.95)
const ATTRIBUTE: Color = Color(0.98, 0.83, 0.42)
const PLAIN: Color = Color(0.78, 0.80, 0.94)

const COLORS: Dictionary[StringName, Color] = {
	&"max_health": HEALTH, &"health_regen": HEALTH,
	&"max_armor": ARMOR, &"armor_strength": ARMOR,
	&"max_gloop": GLOOP, &"gloop_regen": GLOOP, &"silence": GLOOP,
	&"damage_reduction": DEFENCE, &"flat_reduction": DEFENCE, &"physical_resistance": DEFENCE, &"magic_resistance": DEFENCE, &"dodge_chance": DEFENCE,
	&"move_speed": MOVEMENT, &"jump_height": MOVEMENT, &"wall_jump_discount": MOVEMENT, &"action_strength": MOVEMENT, &"size": MOVEMENT,
	&"damage": OFFENCE, &"attack_speed": OFFENCE, &"unarmed_damage": OFFENCE, &"critical_chance": OFFENCE, &"critical_damage": OFFENCE,
	&"physical_damage": OFFENCE, &"magic_damage": OFFENCE,
	&"damage_dealt": OFFENCE, &"damage_taken": DEFENCE, &"healing_taken": HEALTH, &"magic_lifesteal": HEALTH,
	&"physical_lifesteal": HEALTH, &"kill_regen": HEALTH, &"fight_damage": OFFENCE, &"wounded_damage": OFFENCE, &"status_guard": DEFENCE,
	&"status_duration": PLAIN, &"lightness": MOVEMENT, &"bleed_chance": OFFENCE, &"burn_chance": OFFENCE, &"poison_chance": OFFENCE,
	&"added_physical": OFFENCE, &"added_fire": OFFENCE, &"added_poison": OFFENCE, &"spell_discount": GLOOP, &"slow_fall": MOVEMENT,
	&"drop_amount": LOOT, &"drop_quality": LOOT, &"renown": ATTRIBUTE,
	&"hardness": ATTRIBUTE, &"viscosity": ATTRIBUTE, &"dexterity": ATTRIBUTE, &"might": ATTRIBUTE, &"luck": ATTRIBUTE, &"elasticity": ATTRIBUTE,
}

## Rows of seven pixels from the top.
const SHAPES: Dictionary[StringName, String] = {
	&"max_health": ".##.##.|#######|#######|#######|.#####.|..###..|...#...",
	&"health_regen": ".##.##.|###.###|##...##|###.###|.#####.|..###..|...#...",
	&"healing_taken": ".##.##.|#######|#..#..#|#.###.#|.#.#.#.|..###..|...#...",
	&"magic_lifesteal": "#..#..#|.#...#.|.##.##.|#######|.#####.|..###..|...#...",
	&"max_armor": "###.###|###.###|###.###|###.###|.##.##.|.##.##.|..#.#..",
	&"armor_strength": "#######|#..#..#|#.###.#|#..#..#|#.....#|.#...#.|..###..",
	&"max_gloop": "...#...|...#...|..###..|.#####.|.#####.|.#####.|..###..",
	&"gloop_regen": "...#...|...#...|..#.#..|.##.##.|.#...#.|.##.##.|..###..",
	&"damage_reduction": "#######|#.....#|#.###.#|#.....#|#.....#|.#...#.|..###..",
	&"flat_reduction": "#######|.......|.#####.|.......|..###..|.......|...#...",
	&"physical_resistance": "#######|#....##|#...#.#|#..#..#|#.#...#|.#...#.|..###..",
	&"magic_resistance": "...#...|..###..|.#.#.#.|###.###|.#.#.#.|..###..|...#...",
	&"dodge_chance": "#.#.###|#.#.###|#.#.###|#.#.###|#.#.###|#.#.###|#.#.###",
	&"move_speed": "#..#...|.#..#..|..#..#.|...#..#|..#..#.|.#..#..|#..#...",
	&"jump_height": "...#...|..###..|.#.#.#.|...#...|...#...|.......|#######",
	&"wall_jump_discount": "#..####|#....##|#...#.#|#..#..#|#.#....|##.....|#......",
	&"action_strength": "...#...|...#...|#######|.#####.|..###..|.##.##.|.#...#.",
	&"size": "##...##|#.....#|..###..|..###..|..###..|#.....#|##...##",
	&"damage": ".....##|....##.|...##..|#.##...|.##....|#.#....|.#.....",
	&"attack_speed": "..###..|.#.#.#.|#..#..#|#..##.#|#.....#|.#...#.|..###..",
	&"unarmed_damage": ".......|.#.#.#.|#######|#######|#######|.#####.|.#####.",
	&"physical_damage": ".....##|....##.|#..##..|##.#...|.###...|#.##...|.#.....",
	&"magic_damage": "#..#..#|.#...#.|...#...|##.#.##|...#...|.#...#.|#..#..#",
	&"critical_chance": "#..#..#|.#.#.#.|..###..|#######|..###..|.#.#.#.|#..#..#",
	&"critical_damage": "#..#..#|.#.#.#.|..#.#..|##...##|..#.#..|.#.#.#.|#..#..#",
	&"drop_amount": "..###..|...#...|..###..|.#####.|#######|#######|.#####.",
	&"drop_quality": ".#####.|#..#..#|#######|.#.#.#.|..###..|..###..|...#...",
	&"hardness": "#######|#.#...#|#...#.#|#.....#|#.#...#|#....##|#######",
	&"viscosity": "#######|#######|.##.##.|.#..##.|.#...#.|.....#.|.....#.",
	&"dexterity": "....##.|...##..|..##...|.#####.|...##..|..##...|.##....",
	&"might": ".......|##...##|##...##|#######|##...##|##...##|.......",
	&"luck": ".##.##.|.##.##.|##...##|...#...|##...##|.##.##.|.##.##.",
	&"elasticity": ".#####.|#......|.#####.|......#|.#####.|#......|.#####.",
	&"renown": "#..#..#|##.#.##|#######|#######|.#####.|.......|.#####.",
	&"person": "..###..|..###..|..###..|.......|.#####.|#######|#######",
	&"shield": "#######|#..#..#|#..#..#|#######|#..#..#|.#.#.#.|..###..",
	&"angle": "......#|.....#.|....#..|...#...|..#.#..|.#...#.|#######",
	&"hat": ".......|..###..|.#####.|.#####.|.#####.|#######|.......",
	&"armor": "##...##|#######|#######|.#####.|.#####.|.#####.|.#####.",
	&"weapon": ".....##|....##.|...##..|#.##...|.##....|#.#....|.#.....",
	&"accessory": "...#...|..#.#..|.#...#.|..###..|.#####.|.#####.|..###..",
	&"special": ".######|.#....#|.#.##.#|.#....#|.#.##.#|.#....#|######.",
	&"hands": ".......|.#.#.#.|#######|#######|#######|.#####.|.#####.",
	&"horn": "......#|....###|.######|#######|.######|....###|......#",
	&"reliquary": "...#...|..###..|...#...|#######|#.....#|#.###.#|#######",
	&"chalice": "#######|#######|.#####.|..###..|...#...|...#...|.#####.",
	&"card": ".#####.|.#...#.|.#.#.#.|.##.##.|.#.#.#.|.#...#.|.#####.",
	&"banner": "#......|#####..|#####..|####...|#####..|#......|#......",
	&"chain": ".##....|#..#...|.####..|...##..|..####.|...#..#|....##.",
	&"hook": "...#...|...#...|...#...|#..#..#|#..#..#|.#.#.#.|..###..",
	&"cloak": "..###..|.#####.|.#####.|#######|#######|##.#.##|#..#..#",
	&"totem": ".#####.|.#.#.#.|.#####.|..###..|.#####.|.#.#.#.|.#####.",
	&"spirit": ".#####.|#######|#.###.#|#######|#######|#######|#.#.#.#",
	&"arrow": "....###|.....##|....#.#|...#...|..#....|#.#....|##.....",
	&"bullet": ".......|.####..|.#####.|.######|.#####.|.####..|.......",
	&"gear": "..#.#..|.#####.|##...##|.#...#.|##...##|.#####.|..#.#..",
	&"consumable": "..###..|...#...|..###..|.#...#.|#.###.#|#.###.#|.#####.",
	&"physical": ".....##|....##.|...##..|#.##...|.##....|#.#....|.#.....",
	&"fire": "...#...|..##...|..###..|.##.##.|.#.#.#.|.#...#.|..###..",
	&"environment": "#.....#|.#.#.#.|..###..|.#####.|..###..|.#.#.#.|#.....#",
	&"damage_dealt": ".....##|....##.|#..##..|.###...|..##...|.#..#..|#......",
	&"damage_taken": "#.#.#.#|.#.#.#.|..###..|#######|..###..|...#...|...#...",
	&"arcane": "...#...|..#.#..|.#...#.|#..#..#|.#...#.|..#.#..|...#...",
	&"poison": "..###..|...#...|..#.#..|.#...#.|.#####.|.#####.|..###..",
	&"frost": "#..#..#|.#.#.#.|..###..|##.#.##|..###..|.#.#.#.|#..#..#",
	&"lightning": "...##..|..##...|.#####.|...##..|..##...|.##....|.#.....",
	&"pet": ".#...#.|.#.#.#.|...#...|..###..|.#####.|.#####.|..#.#..",
	&"silence": "#..#...|.#.#...|...##..|.##.##.|.###.#.|.####..|..###.#",
	&"spell_discount": "...#...|..#.#..|.#####.|...#...|.#####.|..###..|...#...",
	&"slow_fall": "#######|.#####.|..###..|...#...|.......|...#...|...#...",
	&"physical_lifesteal": ".....##|....##.|.####..|#######|.#####.|..###..|...#...",
	&"kill_regen": "#.#.#.#|.#####.|..###..|.##.##.|#######|.#####.|..###..",
	&"fight_damage": "#.....#|.#...#.|..#.#..|...#...|..#.#..|.#...#.|#.....#",
	&"wounded_damage": ".##.##.|#######|###.###|##...##|.#...#.|..#.#..|...#...",
	&"status_guard": "#######|#.....#|#.#.#.#|#..#..#|#.#.#.#|.#...#.|..###..",
	&"status_duration": "#######|.#...#.|..#.#..|...#...|..#.#..|.#...#.|#######",
	&"lightness": "..###..|.#####.|.#####.|..###..|...#...|..#....|...#...",
	&"bleed_chance": "...#...|...#...|..###..|.##.##.|.#...#.|.##.##.|..###..",
	&"burn_chance": "...#...|..##...|..###..|.##.##.|.#.#.#.|.#...#.|..###..",
	&"poison_chance": "..###..|...#...|..#.#..|.#...#.|.#####.|.#####.|..###..",
	&"added_physical": ".....##|....##.|...##..|#.##..#|.##..##|#.#...#|.#.....",
	&"added_fire": "...#...|..##..#|..###.#|.##.###|.#.#..#|.#...#.|..###..",
	&"added_poison": "..###..|...#..#|..#.###|.#...##|.#####.|.#####.|..###..",
}

## What fills an empty slot of each kind.
const OF_KIND: Dictionary[ItemData.Kind, StringName] = {
	ItemData.Kind.ACCESSORY: &"accessory",
	ItemData.Kind.HAT: &"hat",
	ItemData.Kind.ARMOR: &"armor",
	ItemData.Kind.WEAPON: &"weapon",
	ItemData.Kind.SPECIAL: &"special",
	ItemData.Kind.HANDS: &"hands",
	ItemData.Kind.CONSUMABLE: &"consumable",
	ItemData.Kind.PET: &"pet",
}

static var _sheet: ImageTexture
## Place of each picture on the sheet.
static var _places: Dictionary[StringName, int] = {}


## Draws a picture in its own colour.
static func draw(canvas: CanvasItem, icon: StringName, corner: Vector2) -> void:
	draw_in(canvas, icon, corner, COLORS.get(icon, PLAIN))


## Draws a picture in another colour or size.
static func draw_in(canvas: CanvasItem, icon: StringName, corner: Vector2, color: Color, pixel: float = 1.0) -> void:
	var sheet: ImageTexture = _get_sheet()
	var index: int = _places.get(icon, -1)
	if index >= 0:
		var place: Rect2 = Rect2(index * PIXELS, 0.0, PIXELS, PIXELS)
		canvas.draw_texture_rect_region(sheet, Rect2(corner.floor(), Vector2.ONE * PIXELS * pixel), place, color)


## All pictures side by side, in white.
static func _get_sheet() -> ImageTexture:
	if _sheet != null:
		return _sheet
	var image: Image = Image.create_empty(SHAPES.size() * PIXELS, PIXELS, false, Image.FORMAT_LA8)
	for icon: StringName in SHAPES:
		var index: int = _places.size()
		_places[icon] = index
		var rows: PackedStringArray = SHAPES[icon].split("|")
		for y: int in PIXELS:
			for x: int in PIXELS:
				image.set_pixel(index * PIXELS + x, y, Color(1.0, 1.0, 1.0, 1.0 if rows[y][x] == "#" else 0.0))
	_sheet = ImageTexture.create_from_image(image)
	return _sheet


## Returns the picture of an attribute.
static func of_attribute(kind: AttributeValues.Kind) -> StringName:
	return StringName(AttributeValues.NAMES[kind].to_lower())


## Returns the picture of a kind of damage.
static func of_damage(type: DamageType.Kind) -> StringName:
	return StringName(DamageType.NAMES[type])

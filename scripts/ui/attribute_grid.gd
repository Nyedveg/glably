class_name AttributeGrid
extends RefCounted
## The six attributes in the menu, as small numbers in two rows of three, each with its icon: only what
## the character has now. Green above what class and level give, red below, gold once all its oozes are
## eaten. Oozes eaten show as +x in the colour of their ooze. The name is in the tooltip.

const TOP: float = 162.0
## Three are as wide as the bag.
const CELL: Vector2 = Vector2(72.0, 10.0)
const COLUMNS: int = 3
## Between columns, and between rows.
const GAP: float = 0.0
const ROW_GAP: float = 1.0
const LEFT: float = 10.0
const ABOVE: Color = Color(0.52, 0.92, 0.42)
const BELOW: Color = Color(1.0, 0.42, 0.42)
## Every ooze of it eaten.
const FULL: Color = Color(0.98, 0.83, 0.42)

static var _ooze_colors: Dictionary[AttributeValues.Kind, Color] = {}


## Draws the six, with the upper left corner of the menu at 0.
static func draw(canvas: CanvasItem, player: Player, mouse: Vector2) -> void:
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		var rect: Rect2 = rect_of(kind)
		if rect.has_point(mouse):
			canvas.draw_rect(rect, Color(0.22, 0.20, 0.36))
		var baseline: float = rect.position.y + 8.0
		StatIcon.draw_in(canvas, StatIcon.of_attribute(kind), Vector2(rect.position.x + 2.0, baseline - 7.0), StatIcon.ATTRIBUTE)
		var total: String = str(roundi(player.attributes.total.get_value(kind)))
		PixelFont.draw(canvas, Vector2(rect.position.x + 12.0, baseline), total, color_of(player, kind))
		var eaten: int = oozes_of(player, kind)
		if eaten > 0:
			PixelFont.draw(canvas, Vector2(rect.position.x + 14.0 + PixelFont.width_of(total), baseline), "+%d" % eaten, ooze_color(kind))


## Where an attribute is drawn, with the upper left corner of the menu at 0.
static func rect_of(kind: AttributeValues.Kind) -> Rect2:
	var index: int = AttributeValues.NAMES.keys().find(kind)
	var column: int = index % COLUMNS
	var row: int = floori(index / float(COLUMNS))
	return Rect2(Vector2(LEFT + column * (CELL.x + GAP), TOP + row * (CELL.y + ROW_GAP)), CELL)


## Bottom of the grid.
static func bottom() -> float:
	var rows: int = ceili(AttributeValues.NAMES.size() / float(COLUMNS))
	return TOP + rows * (CELL.y + ROW_GAP)


## Returns the row of the attribute at a point, for its tooltip, or null.
static func row_at(player: Player, point: Vector2) -> CharacterSheet.Row:
	if point.y < TOP or point.y > bottom():
		return null
	for row: CharacterSheet.Row in CharacterSheet.rows(player):
		if row.kind >= 0 and rect_of(row.kind as AttributeValues.Kind).has_point(point):
			row.top = rect_of(row.kind as AttributeValues.Kind).position.y
			return row
	return null


## Gold once every ooze of it that fits is eaten, else green above what class and level give, red
## below, white otherwise.
static func color_of(player: Player, kind: AttributeValues.Kind) -> Color:
	if is_full(player, kind):
		return FULL
	var difference: float = player.attributes.total.get_value(kind) - player.attributes.own.get_value(kind)
	if difference > 0.01:
		return ABOVE
	return BELOW if difference < -0.01 else ItemCardView.TEXT


## Returns true when no more oozes of an attribute fit.
static func is_full(player: Player, kind: AttributeValues.Kind) -> bool:
	return player.attributes.ooze_room(kind) < 1.0


static func oozes_of(player: Player, kind: AttributeValues.Kind) -> int:
	return roundi(player.attributes.oozes.get_value(kind))


## The colour of the ooze of an attribute, taken from its material.
static func ooze_color(kind: AttributeValues.Kind) -> Color:
	if not _ooze_colors.has(kind):
		var path: String = "res://resources/materials/ooze_%s.tres" % String(AttributeValues.NAMES[kind]).to_lower()
		var material: ShaderMaterial = load(path) as ShaderMaterial if ResourceLoader.exists(path) else null
		var color: Variant = material.get_shader_parameter(&"base_color") if material != null else null
		_ooze_colors[kind] = (color as Color).lightened(0.2) if color is Color else StatIcon.ATTRIBUTE
	return _ooze_colors[kind]

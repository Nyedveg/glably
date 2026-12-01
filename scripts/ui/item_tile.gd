class_name ItemTile
extends RefCounted
## Draws items in cells and slots: the icon in its frame with the tier. Red behind it means that the
## own class cannot wear it.

const BACK: Color = Color(0.25, 0.23, 0.42)
const BACK_LIT: Color = Color(0.34, 0.33, 0.58)
const BACK_UNUSABLE: Color = Color(0.46, 0.10, 0.14)
const CELL_COLOR: Color = Color(0.19, 0.17, 0.31)
const CELL_EDGE: Color = Color(0.26, 0.24, 0.41)
const EMPTY_ICON: Color = Color(0.34, 0.32, 0.52)
const MARK_SIZE: float = 7.0


## Draws an item. [param cell] is the size of a cell.
static func draw(canvas: CanvasItem, item: ItemInstance, rect: Rect2, player: Player, icons: ItemIcons, cell: int, is_lit: bool = false, alpha: float = 1.0) -> void:
	var inside: Rect2 = rect.grow(-1.0)
	canvas.draw_rect(inside, Color(back_of(item, player, is_lit), alpha))
	var icon_size: Vector2 = Vector2(item.data.grid_size * cell)
	# Larger than its slot, like a pet in the ring: shrunk to fit.
	icon_size *= minf(1.0, minf(rect.size.x / icon_size.x, rect.size.y / icon_size.y))
	var pixels: Vector2i = Vector2i(icon_size.round())
	var corner: Vector2 = (rect.position + (rect.size - Vector2(pixels)) * 0.5).floor()
	canvas.draw_texture_rect(icons.get_icon(item, pixels), Rect2(corner, pixels), false, Color(1.0, 1.0, 1.0, alpha))
	var item_set: ItemSet = ItemSetRegistry.find_for(item.data.id)
	var worn: int = player.inventory.worn_pieces(item_set).size() if item_set != null else 0
	ItemFrame.draw(canvas, inside, item, worn, alpha)
	if item.count > 1:
		PixelFont.draw_outlined(canvas, rect.position + Vector2(3.0, 10.0), str(item.count), Color(1.0, 1.0, 1.0, alpha), Color(TierMark.OUTLINE, alpha))
	if item.has_tier():
		var mark: Vector2 = rect.end - Vector2(TierMark.width_of(item.quality, MARK_SIZE) + 3.0, MARK_SIZE * 0.5 + 3.0)
		TierMark.draw(canvas, item.quality, mark.floor(), MARK_SIZE, Color(item.quality.color, alpha), Color(TierMark.OUTLINE, alpha))


## Returns the colour behind an item.
static func back_of(item: ItemInstance, player: Player, is_lit: bool) -> Color:
	if not item.data.allows_class(player.inventory.character_class):
		return BACK_UNUSABLE
	return BACK_LIT if is_lit else BACK


## Draws the cells of a bag.
static func draw_cells(canvas: CanvasItem, corner: Vector2, size: Vector2i, cell: int) -> void:
	canvas.draw_rect(Rect2(corner, Vector2(size * cell)).grow(1.0), CELL_EDGE)
	for y: int in size.y:
		for x: int in size.x:
			canvas.draw_rect(Rect2(corner + Vector2(x, y) * cell, Vector2.ONE * cell).grow(-0.5), CELL_COLOR)


## Draws an empty slot, with a picture of what belongs there.
static func draw_slot(canvas: CanvasItem, rect: Rect2, icon: StringName) -> void:
	canvas.draw_rect(rect, CELL_EDGE)
	canvas.draw_rect(rect.grow(-1.0), CELL_COLOR)
	var pixel: float = 2.0 if rect.size.x >= 40.0 else 1.0
	var corner: Vector2 = rect.get_center() - Vector2.ONE * StatIcon.PIXELS * pixel * 0.5
	StatIcon.draw_in(canvas, icon, corner, EMPTY_ICON, pixel)

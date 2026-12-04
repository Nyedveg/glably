class_name VaultPanel
extends Control
## One of the vault's chests beside the inventory, while the player stands at a chest of the vault: a tab for
## every chest (the character's own first, then the shared ones in gold), the cells of the one chosen, and what
## it is. Gets its input from [InventoryPanel], so that items are dragged between the chest and the bag as
## between cells of the bag; never changes anything itself.

const CELL: int = 24
const PADDING: float = 8.0
const LINE_HEIGHT: float = 14.0
const TAB_SIZE: Vector2 = Vector2(18.0, 14.0)
const GAP: float = 6.0

@export var panel: InventoryPanel
@export var icons: ItemIcons
@export var back_color: Color = Color(0.12, 0.10, 0.21, 0.97)
@export var line_color: Color = Color(0.36, 0.33, 0.54)
@export var button_color: Color = Color(0.22, 0.20, 0.36)
@export var lit_color: Color = Color(0.36, 0.40, 0.66)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
@export var faint_color: Color = Color(0.62, 0.62, 0.80)
## Tabs and name of the shared chests.
@export var shared_color: Color = Color(0.92, 0.74, 0.34)

var player: Player
## The chest in the world the player stands at, or null while none is shown.
var at: VaultChest
## Which chest is shown, see [method Inventory.chests].
var chest: int = 0


func bind(new_player: Player) -> void:
	player = new_player


## Shows the chest a player uses, or nothing with null.
func show_chest(new_at: VaultChest) -> void:
	at = new_at
	visible = at != null
	if at != null:
		chest = clampi(at.chest, 0, player.inventory.chests().size() - 1)
	queue_redraw()


func is_shown() -> bool:
	return visible and at != null and chest < player.inventory.chests().size()


## Returns true while the player stands close enough to the chest.
func is_near() -> bool:
	return at != null and player.global_position.distance_to(at.global_position) <= at.reach + 1.0


## The chest shown.
func grid() -> InventoryGrid:
	return player.inventory.chests()[chest]


## Returns true if a chest is shared by every character of the machine, false for the character's own.
func is_shared(index: int) -> bool:
	return index >= player.inventory.personal.size()


## Area of the panel on the screen.
func rect() -> Rect2:
	var cells: Vector2 = Vector2(player.inventory.chest_size * CELL)
	var box: Vector2 = Vector2(cells.x + PADDING * 2.0, PADDING * 2.0 + TAB_SIZE.y + GAP + LINE_HEIGHT * 2.0 + cells.y)
	return Rect2(Vector2(panel.origin().x - box.x - 5.0, (size.y - box.y) * 0.5).floor(), box)


## Returns true if a point of the screen is on the panel.
func contains(point: Vector2) -> bool:
	return is_shown() and rect().has_point(point)


## The chest's cells on the screen.
func cells_rect() -> Rect2:
	var corner: Vector2 = rect().position + Vector2(PADDING, PADDING + TAB_SIZE.y + GAP + LINE_HEIGHT)
	return Rect2(corner, Vector2(player.inventory.chest_size * CELL))


## The cell under a point of the screen.
func cell_at(point: Vector2) -> Vector2i:
	return Vector2i(((point - cells_rect().position) / CELL).floor())


## Returns the item at a point of the screen, or null.
func item_at(point: Vector2) -> ItemInstance:
	return grid().item_at(cell_at(point)) if is_shown() and cells_rect().has_point(point) else null


## Where an item of the chest shown is drawn on the screen, or an empty rect.
func rect_of(item: ItemInstance) -> Rect2:
	var cell: Vector2i = grid().cell_of(item) if is_shown() and item != null else InventoryGrid.NO_CELL
	if cell == InventoryGrid.NO_CELL:
		return Rect2()
	return Rect2(cells_rect().position + Vector2(cell) * CELL, Vector2(item.data.grid_size * CELL))


## The tab of a chest: the character's own first, then a gap, then the shared ones.
func tab_rect(index: int) -> Rect2:
	var left: float = PADDING + index * (TAB_SIZE.x + 2.0) + (GAP * 2.0 if is_shared(index) else 0.0)
	return Rect2(rect().position + Vector2(left, PADDING), TAB_SIZE)


## Shows the chest whose tab is at a point of the screen. Returns true if there was one.
func click(point: Vector2) -> bool:
	for i: int in player.inventory.chests().size():
		if tab_rect(i).has_point(point):
			chest = i
			return true
	return false


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if not is_shown():
		return
	var box: Rect2 = rect()
	draw_rect(box, back_color)
	draw_rect(box, line_color, false, 1.0)
	for i: int in player.inventory.chests().size():
		_draw_tab(i)
	var shared: bool = is_shared(chest)
	var number: int = chest - player.inventory.personal.size() + 1 if shared else chest + 1
	var title_line: float = cells_rect().position.y - 4.0
	PixelFont.draw(self, Vector2(box.position.x + PADDING, title_line), ("Shared chest %d" if shared else "Your chest %d") % number,
		shared_color if shared else text_color)
	PixelFont.draw_right(self, Vector2(box.end.x - PADDING, title_line), "all your characters" if shared else "this character only", faint_color)
	var cells: Rect2 = cells_rect()
	ItemTile.draw_cells(self, cells.position, player.inventory.chest_size, CELL)
	var hovered: ItemInstance = panel.hovered_item()
	for item: ItemInstance in grid().items():
		# The one being dragged is drawn at the mouse.
		if not (panel.is_dragging() and item == hovered):
			ItemTile.draw(self, item, rect_of(item), player, icons, CELL, item == hovered)
	var note: String = "Shared by every character of yours here" if shared else "Lost when this character is gone"
	PixelFont.draw(self, Vector2(box.position.x + PADDING, cells.end.y + 11.0), note, faint_color)


func _draw_tab(index: int) -> void:
	var area: Rect2 = tab_rect(index)
	var shown: bool = index == chest
	var tint: Color = shared_color if is_shared(index) else text_color
	draw_rect(area, lit_color if shown or area.has_point(panel.mouse_position()) else button_color)
	draw_rect(area, tint if shown else line_color, false, 1.0)
	var number: int = index - player.inventory.personal.size() + 1 if is_shared(index) else index + 1
	var faint: Color = shared_color.darkened(0.3) if is_shared(index) else faint_color
	PixelFont.draw_centered(self, area.position + Vector2(area.size.x * 0.5, 10.0), str(number), tint if shown else faint)

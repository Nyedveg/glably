class_name InventoryPanel
extends Control
## The open inventory: one panel at the right edge with, from the top, the equipment slots around a
## view of the character ([CharacterView]), the attributes, the hotbar, the bag and the hints. While
## trading or talking to a merchant, their panel stands left of it. Turns drags and clicks into
## [InventoryCommand]s and, while trading, [TradeCommand]s; a merchant's panel makes
## [MerchantCommand]s. Never changes the inventory itself. Details of items are shown by
## [ItemCards], in the free screen left of it. Covers the whole screen, so items can be dragged
## between slots and bag.

const CELL: int = 24
const PANEL_SIZE: Vector2 = Vector2(236.0, 360.0)
## Baseline of the header: class, experience, level, renown.
const HEADER_LINE: float = 10.0
## Below the attributes ([AttributeGrid]), with room for the keys above the slots.
const HOTBAR_TOP: float = 197.0
## Between two hotbar slots. Nine fill the panel: 9 x 24 + 8 x 2 = 232.
const HOTBAR_GAP: float = 2.0
const BAG_POSITION: Vector2 = Vector2(22.0, 224.0)
const HINTS_TOP: float = 346.0
const NO_SLOT: int = -1
## The view of the character, under the weapons.
const VIEW_RECT: Rect2 = Rect2(8, 88, 64, 72)

## Equipment slots in the panel, under the header: weapons, armor and hat in a row, then beside the
## view the hands and special, and under them the pet and the accessories. The view shows the front,
## so the right hand's weapon is on the left.
const RING_RECTS: Dictionary[Equipment.Slot, Rect2] = {
	Equipment.Slot.WEAPON_RIGHT: Rect2(8, 14, 48, 72),
	Equipment.Slot.WEAPON_LEFT: Rect2(60, 14, 48, 72),
	Equipment.Slot.ARMOR: Rect2(112, 14, 48, 72),
	Equipment.Slot.HAT: Rect2(180, 14, 48, 48),
	Equipment.Slot.HANDS: Rect2(76, 88, 24, 24),
	Equipment.Slot.SPECIAL: Rect2(102, 88, 24, 24),
	Equipment.Slot.PET: Rect2(76, 114, 48, 48),
	Equipment.Slot.ACCESSORY_1: Rect2(128, 114, 24, 24),
	Equipment.Slot.ACCESSORY_2: Rect2(154, 114, 24, 24),
	Equipment.Slot.ACCESSORY_3: Rect2(180, 114, 24, 24),
}
@export var panel_color: Color = Color(0.12, 0.10, 0.21, 0.97)
## Behind the view of the character.
@export var view_color: Color = Color(0.17, 0.15, 0.28)
@export var upgrade_color: Color = Color(0.50, 0.92, 0.48)
@export var line_color: Color = Color(0.36, 0.33, 0.54)
@export var button_color: Color = Color(0.22, 0.20, 0.36)
@export var lit_color: Color = Color(0.36, 0.40, 0.66)
@export var valid_color: Color = Color(0.42, 0.82, 0.35, 0.55)
@export var invalid_color: Color = Color(0.92, 0.32, 0.36, 0.55)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
@export var faint_color: Color = Color(0.62, 0.62, 0.80)
@export var arrow_color: Color = Color(0.75, 0.90, 1.0)
@export var icons: ItemIcons
## Shown beside this while trading.
@export var trade: TradePanel
## Offers of a merchant being talked to.
@export var merchant: MerchantPanel
## The character, drawn among the equipment slots.
@export var view: CharacterView

var player: Player
## 0 is outside the screen, 1 is fully open.
var openness: float = 0.0:
	set(value):
		openness = value
		queue_redraw()

var _dragged: ItemInstance
## Cell of the item the mouse grabbed.
var _grab_cell: Vector2i = Vector2i.ZERO
## On the screen.
var _mouse: Vector2 = Vector2(-100.0, -100.0)
var _hovered: ItemInstance
## Bag items that would be better than what they replace, by uid. Worked out after changes only.
var _upgrades: Dictionary[int, bool] = {}
var _upgrades_stale: bool = true


## Shows the inventory of a player.
func bind(new_player: Player) -> void:
	player = new_player
	player.inventory.changed.connect(queue_redraw)
	player.inventory.changed.connect(_mark_upgrades)
	player.attributes.changed.connect(_mark_upgrades)
	if view != null:
		view.size = Vector2i(VIEW_RECT.size)
		view.bind(player)


## Stops dragging without doing anything.
func cancel_drag() -> void:
	_dragged = null
	queue_redraw()


## Where the mouse is on the screen.
func mouse_position() -> Vector2:
	return _mouse


## Top left corner of the panel on the screen.
func origin() -> Vector2:
	return Vector2(size.x - PANEL_SIZE.x * openness, (size.y - PANEL_SIZE.y) * 0.5).floor()


## How much of the screen is left of the panel, and of a trade's or merchant's panel beside it, where
## the cards go.
func free_width() -> float:
	var left: float = origin().x
	if trade != null and player != null and player.trading.session != null:
		left = minf(left, trade.rect().position.x)
	if merchant != null and merchant.is_shown():
		left = minf(left, merchant.rect().position.x)
	return left


## Where the view of the character is drawn on the screen.
func view_rect() -> Rect2:
	var rect: Rect2 = VIEW_RECT
	rect.position += origin()
	return rect


## Where a slot is drawn on the screen. The hotbar is centred, however many slots it has.
func slot_rect(slot: Equipment.Slot) -> Rect2:
	var rect: Rect2 = RING_RECTS.get(slot, Rect2())
	if slot in Hotbar.SLOTS:
		var count: int = Hotbar.SLOTS.size()
		var left: float = floorf((PANEL_SIZE.x - (count * CELL + (count - 1) * HOTBAR_GAP)) * 0.5)
		rect = Rect2(left + Hotbar.SLOTS.find(slot) * (CELL + HOTBAR_GAP), HOTBAR_TOP, CELL, CELL)
	rect.position += origin()
	return rect


## Where the item whose details are wanted is on the screen: its cells or slot, or a small square at
## the mouse while one is dragged.
func hovered_rect() -> Rect2:
	var item: ItemInstance = hovered_item()
	if item == null or _dragged != null:
		return Rect2(_mouse - Vector2.ONE * 6.0, Vector2.ONE * 12.0)
	if trade != null and trade.contains(_mouse):
		return trade.rect_of(item)
	if merchant != null and merchant.contains(_mouse):
		return merchant.rect_at(_mouse)
	return _rect_of(item)


## Returns the item whose details are wanted: the dragged one or the one under the mouse.
func hovered_item() -> ItemInstance:
	if _dragged != null:
		return _dragged
	if trade != null and trade.contains(_mouse):
		return trade.item_at(_mouse)
	if merchant != null and merchant.contains(_mouse):
		return merchant.item_at(_mouse)
	return _item_under_mouse()


## Returns true while an item is dragged.
func is_dragging() -> bool:
	return _dragged != null


## Drops the bag or worn item under the mouse, as dragging it out would. Not while dragging, trading or
## talking to a merchant. Returns true if a drop was queued.
func drop_hovered() -> bool:
	var item: ItemInstance = _item_under_mouse() if player != null and _dragged == null else null
	if item == null or _is_dealing():
		return false
	player.queue_command(InventoryCommand.drop(item))
	return true


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	# Experience, the hotbar's wait and the slide change all the time; drawing is cheap.
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position
	if event is InputEventMouseButton:
		_on_mouse_button(event as InputEventMouseButton)
		accept_event()


func _on_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if _dragged != null:
				_finish_drag()
		elif trade != null and trade.contains(_mouse):
			trade.click(_mouse)
		elif merchant != null and merchant.contains(_mouse):
			merchant.click(_mouse)
		elif not (event.shift_pressed and _use_under_mouse()):
			_start_drag()
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and _dragged == null:
		if trade != null and trade.contains(_mouse):
			trade.click(_mouse)
		elif merchant != null and merchant.contains(_mouse):
			merchant.click(_mouse)
		else:
			_quick_move()


func _start_drag() -> void:
	_dragged = _item_under_mouse()
	if _dragged == null:
		return
	var cell: Vector2i = player.inventory.bag.cell_of(_dragged)
	if cell != InventoryGrid.NO_CELL:
		_grab_cell = _cell_under_mouse() - cell
	else:
		# From a slot: hold it by its middle.
		_grab_cell = (_dragged.data.grid_size - Vector2i.ONE) / 2


func _finish_drag() -> void:
	var dragged: ItemInstance = _dragged
	if trade != null and trade.contains(_mouse):
		_dragged = null
		player.queue_trade(TradeCommand.offer(dragged))
		return
	if merchant != null and merchant.contains(_mouse):
		_dragged = null
		merchant.pick(dragged)
		return
	var command: InventoryCommand = _drop_command()
	_dragged = null
	if command != null:
		player.queue_command(command)


## Uses the consumable under the mouse, in the bag or the hotbar. Returns false if there is none.
func _use_under_mouse() -> bool:
	var item: ItemInstance = _item_under_mouse()
	if item == null or not item.data is ConsumableData:
		return false
	player.queue_command(InventoryCommand.use(item))
	return true


## Offers an item while trading, or puts it into a merchant's box to trade up. Otherwise equips from
## the bag, swapping with what is worn, and takes off from a slot.
func _quick_move() -> void:
	var item: ItemInstance = _item_under_mouse()
	if item == null:
		return
	var is_in_bag: bool = player.inventory.bag.find(item.uid) != null
	if is_in_bag and player.trading.session != null:
		player.queue_trade(TradeCommand.offer(item))
	elif is_in_bag and merchant != null and merchant.is_shown():
		merchant.pick(item)
	elif is_in_bag:
		player.queue_command(InventoryCommand.to_slot(item))
	else:
		player.queue_command(InventoryCommand.to_bag(item))


## What letting go of the dragged item here would do. Null for nothing.
func _drop_command() -> InventoryCommand:
	var below: ItemInstance = _item_under_mouse()
	var scroll: SpecialData = _dragged.data as SpecialData
	if below != null and below.data is TomeData and scroll != null and scroll.is_scroll:
		return InventoryCommand.inscribe(_dragged, below)
	var slot: int = _slot_under_mouse()
	if slot != NO_SLOT:
		return InventoryCommand.to_slot(_dragged, slot)
	if _bag_rect().has_point(_mouse):
		return InventoryCommand.to_bag(_dragged, _target_cell())
	if Rect2(origin(), PANEL_SIZE).has_point(_mouse):
		return null
	# Nothing is thrown away by accident while trading.
	return InventoryCommand.drop(_dragged) if not _is_dealing() else null


## Trading with a player, or talking to a merchant.
func _is_dealing() -> bool:
	return player.trading.session != null or (merchant != null and merchant.is_shown())


## The bag on the screen.
func _bag_rect() -> Rect2:
	return Rect2(origin() + BAG_POSITION, Vector2(player.inventory.bag.size * CELL))


func _cell_under_mouse() -> Vector2i:
	return Vector2i(((_mouse - origin() - BAG_POSITION) / CELL).floor())


## Top left cell of the dragged item, kept inside the bag.
func _target_cell() -> Vector2i:
	var last: Vector2i = player.inventory.bag.size - _dragged.data.grid_size
	return (_cell_under_mouse() - _grab_cell).clamp(Vector2i.ZERO, last)


func _slot_under_mouse() -> int:
	for slot: Equipment.Slot in Hotbar.SLOTS + RING_RECTS.keys():
		if slot_rect(slot).has_point(_mouse):
			return slot
	return NO_SLOT


func _item_under_mouse() -> ItemInstance:
	var slot: int = _slot_under_mouse()
	if slot != NO_SLOT:
		return player.inventory.equipment.get_item(slot as Equipment.Slot)
	if _bag_rect().has_point(_mouse):
		return player.inventory.bag.item_at(_cell_under_mouse())
	return null


## Returns the attribute row under the mouse, for its tooltip, or null.
func hovered_row() -> CharacterSheet.Row:
	if player == null or _dragged != null:
		return null
	return AttributeGrid.row_at(player, _mouse - origin())


## Where the tooltip of an attribute goes: left of the menu, beside the row, on the screen.
func tooltip_corner(row: CharacterSheet.Row, tip: CharacterSheet.Tip) -> Vector2:
	var height: float = StatTooltip.height_of(tip)
	var top: float = clampf(origin().y + row.top - 6.0, 4.0, size.y - height - 4.0)
	return Vector2(origin().x - StatTooltip.WIDTH - 6.0, top).floor()


func _draw() -> void:
	if player == null:
		return
	_hovered = hovered_item()
	draw_set_transform(origin())
	draw_rect(Rect2(Vector2.ZERO, PANEL_SIZE), panel_color)
	draw_rect(Rect2(Vector2.ZERO, Vector2(2.0, PANEL_SIZE.y)), line_color)
	_draw_header()
	AttributeGrid.draw(self, player, _mouse - origin())
	_draw_bag()
	_draw_hints()
	draw_set_transform(Vector2.ZERO)
	_draw_view()
	for slot: Equipment.Slot in Hotbar.SLOTS + RING_RECTS.keys():
		_draw_slot(slot)
	_draw_target()
	var row: CharacterSheet.Row = hovered_row()
	if row != null:
		var tip: CharacterSheet.Tip = CharacterSheet.tip(player, row)
		StatTooltip.draw(self, tip, tooltip_corner(row, tip))
	if _dragged != null:
		var corner: Vector2 = _mouse - (Vector2(_grab_cell) + Vector2.ONE * 0.5) * CELL
		ItemTile.draw(self, _dragged, Rect2(corner.floor(), Vector2(_dragged.data.grid_size * CELL)), player, icons, CELL, true, 0.85)


## Class, experience, level and renown.
func _draw_header() -> void:
	PixelFont.draw(self, Vector2(8.0, HEADER_LINE), player.character_class.display_name, text_color)
	var progression: Progression = player.progression
	var level: String = "Level %d" % progression.level
	var right: float = PANEL_SIZE.x - 8.0
	if progression.renown > 0:
		var renown: String = str(progression.renown)
		PixelFont.draw_right(self, Vector2(right, HEADER_LINE), renown, StatIcon.ATTRIBUTE)
		right -= PixelFont.width_of(renown) + 1.0
		StatIcon.draw(self, &"renown", Vector2(right - 7.0, HEADER_LINE - 7.0))
		right -= 12.0
	PixelFont.draw_right(self, Vector2(right, HEADER_LINE), level, faint_color)
	right -= PixelFont.width_of(level) + 8.0
	PixelFont.draw_right(self, Vector2(right, HEADER_LINE), xp_text(progression), line_color.lightened(0.25))


## Experience so far and what the next level needs, or the next point of renown at the highest.
static func xp_text(progression: Progression) -> String:
	return "XP %d / %d" % [floori(progression.xp), ceili(progression.needed())]


## The view of the character, among the slots.
func _draw_view() -> void:
	var shown: Rect2 = view_rect()
	draw_rect(shown, view_color)
	if view != null:
		draw_texture_rect(view.get_texture(), shown, false)
	draw_rect(shown, line_color, false, 1.0)


func _draw_slot(slot: Equipment.Slot) -> void:
	var equipment: Equipment = player.inventory.equipment
	var rect: Rect2 = slot_rect(slot)
	var item: ItemInstance = equipment.get_item(slot)
	ItemTile.draw_slot(self, rect, StatIcon.OF_KIND[Equipment.KIND_OF[slot]])
	var index: int = Hotbar.SLOTS.find(slot)
	if index >= 0 and index < InputActions.USE.size():
		PixelFont.draw(self, rect.position + Vector2(9.0, -2.0), CommandArrows.key_name(InputActions.USE[index]), faint_color)
	if item != null and item != _dragged:
		ItemTile.draw(self, item, rect, player, icons, CELL, item == _hovered)
	elif slot == Equipment.Slot.WEAPON_LEFT and equipment.is_two_handed():
		# The hand is taken by a two-handed weapon.
		draw_line(rect.position + Vector2(8.0, 8.0), rect.end - Vector2(8.0, 8.0), line_color, 2.0)


func _draw_bag() -> void:
	var bag: InventoryGrid = player.inventory.bag
	ItemTile.draw_cells(self, BAG_POSITION, bag.size, CELL)
	for item: ItemInstance in bag.items():
		if item != _dragged:
			var rect: Rect2 = Rect2(BAG_POSITION + Vector2(bag.cell_of(item)) * CELL, Vector2(item.data.grid_size * CELL))
			var is_offered: bool = player.trading.is_offering(item) or (merchant != null and item in merchant.picked)
			ItemTile.draw(self, item, rect, player, icons, CELL, item == _hovered, 0.35 if is_offered else 1.0)
			if is_marked_upgrade(item) and not is_offered:
				_draw_upgrade(rect)


## A small arrow in the upper right corner of a bag item that would be better than what it replaces.
func _draw_upgrade(rect: Rect2) -> void:
	var middle: Vector2 = Vector2(rect.end.x - 6.0, rect.position.y + 5.0)
	draw_rect(Rect2(middle + Vector2(-4.0, -3.0), Vector2(9.0, 6.0)), Color(TierMark.OUTLINE, 0.85))
	ItemCardView.arrow(self, middle, 1, upgrade_color)


## Returns true if a bag item is marked as better than what it would replace ([method ItemCard.is_upgrade]).
func is_marked_upgrade(item: ItemInstance) -> bool:
	if _upgrades_stale:
		_upgrades_stale = false
		_upgrades.clear()
		for other: ItemInstance in player.inventory.bag.items():
			_upgrades[other.uid] = ItemCard.is_upgrade(other, player)
	return _upgrades.get(item.uid, false)


func _mark_upgrades() -> void:
	_upgrades_stale = true


## Colours where the dragged item would go.
func _draw_target() -> void:
	if _dragged == null or (trade != null and trade.contains(_mouse)):
		return
	var command: InventoryCommand = _drop_command()
	if command == null or command.type == InventoryCommand.Type.DROP:
		return
	var color: Color = valid_color if player.inventory.can_apply(command) else invalid_color
	if command.type == InventoryCommand.Type.INSCRIBE:
		draw_rect(_rect_of(player.inventory.find(command.target)), color)
	elif command.type == InventoryCommand.Type.MOVE_TO_SLOT:
		draw_rect(slot_rect(command.slot as Equipment.Slot), color)
	else:
		draw_rect(Rect2(origin() + BAG_POSITION + Vector2(command.cell) * CELL, Vector2(_dragged.data.grid_size * CELL)), color)


## Where an item is drawn on the screen.
func _rect_of(item: ItemInstance) -> Rect2:
	var slot: int = player.inventory.equipment.slot_of(item)
	if slot != NO_SLOT:
		return slot_rect(slot as Equipment.Slot)
	return Rect2(origin() + BAG_POSITION + Vector2(player.inventory.bag.cell_of(item)) * CELL, Vector2(item.data.grid_size * CELL))


## What the buttons do here. Dropping is left out while dealing, where it does nothing.
func _draw_hints() -> void:
	var hints: Array = [[InputActions.ATTACK_ALT, "offer"], [InputActions.ATTACK, "drag to move"]]
	if not _is_dealing():
		hints = [[InputActions.ATTACK_ALT, "wear, take off"], [InputActions.ATTACK, "drag out: drop"], [InputActions.EQUIP, "drop"]]
	var left: float = 8.0
	for hint: Array in hints:
		var button: StringName = hint[0]
		var text: String = hint[1]
		left += CommandArrows.draw_command(self, [button], Vector2(left, HINTS_TOP + 6.0), 10.0, 0.0, arrow_color) + 4.0
		PixelFont.draw(self, Vector2(left, HINTS_TOP + 10.0), text, faint_color)
		left += PixelFont.width_of(text) + 10.0

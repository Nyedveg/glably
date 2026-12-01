class_name TradePanel
extends Control
## The two offers of a trade, beside the inventory. Clicks become [TradeCommand]s. Gets its input from
## [InventoryPanel], so that items can be dragged here.

const CELL: int = 24
const PADDING: float = 8.0
const TITLE_HEIGHT: float = 14.0
const BUTTON_HEIGHT: float = 18.0
const GAP: float = 8.0

@export var panel: InventoryPanel
@export var icons: ItemIcons
@export var back_color: Color = Color(0.12, 0.10, 0.21, 0.97)
@export var line_color: Color = Color(0.36, 0.33, 0.54)
@export var button_color: Color = Color(0.22, 0.20, 0.36)
@export var lit_color: Color = Color(0.36, 0.40, 0.66)
@export var accepted_color: Color = Color(0.32, 0.62, 0.30)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
@export var faint_color: Color = Color(0.62, 0.62, 0.80)
## Accepting, and a click on Accept while the trade cannot be accepted yet.
@export var confirm_sound: ChipSound = preload("res://resources/sounds/confirm.tres")
@export var deny_sound: ChipSound = preload("res://resources/sounds/deny.tres")

var player: Player

var _session: TradeSession


## Follows the trades of a player.
func bind(new_player: Player) -> void:
	player = new_player
	player.trading.session_changed.connect(_on_session_changed)


## Area of the panel on the screen.
func rect() -> Rect2:
	var cells: Vector2 = Vector2(TradeSession.OFFER_SIZE * CELL)
	var box: Vector2 = Vector2(cells.x + PADDING * 2.0, PADDING * 2.0 + (TITLE_HEIGHT + cells.y) * 2.0 + GAP * 2.0 + BUTTON_HEIGHT)
	return Rect2(Vector2(panel.origin().x - box.x - 5.0, (size.y - box.y) * 0.5).floor(), box)


## Returns true if a point of the screen is on the panel.
func contains(point: Vector2) -> bool:
	return visible and _session != null and rect().has_point(point)


## Returns the offered item at a point of the screen, or null.
func item_at(point: Vector2) -> ItemInstance:
	if _session == null:
		return null
	for side: int in 2:
		var area: Rect2 = offer_rect(side)
		if area.has_point(point):
			return _session.offers[side].item_at(Vector2i(((point - area.position) / CELL).floor()))
	return null


## Where an offered item is drawn on the screen, or an empty rect.
func rect_of(item: ItemInstance) -> Rect2:
	if _session == null or item == null:
		return Rect2()
	for side: int in 2:
		var cell: Vector2i = _session.offers[side].cell_of(item)
		if cell != InventoryGrid.NO_CELL:
			return Rect2(offer_rect(side).position + Vector2(cell) * CELL, Vector2(item.data.grid_size * CELL))
	return Rect2()


## Cells of an offer on the screen. The partner's are at the top.
func offer_rect(side: int) -> Rect2:
	var cells: Vector2 = Vector2(TradeSession.OFFER_SIZE * CELL)
	var row: int = 1 if side == _own_side() else 0
	return Rect2(rect().position + Vector2(PADDING, PADDING + TITLE_HEIGHT + row * (cells.y + TITLE_HEIGHT + GAP)), cells)


func accept_rect() -> Rect2:
	var box: Rect2 = rect()
	return Rect2(box.position.x + PADDING, box.end.y - PADDING - BUTTON_HEIGHT, (box.size.x - PADDING * 2.0) * 0.6 - 3.0, BUTTON_HEIGHT)


func cancel_rect() -> Rect2:
	var accept: Rect2 = accept_rect()
	return Rect2(accept.end.x + 6.0, accept.position.y, rect().end.x - PADDING - accept.end.x - 6.0, BUTTON_HEIGHT)


## Reacts to a click at a point of the screen.
func click(point: Vector2) -> void:
	if _session == null:
		return
	var own: ItemInstance = _session.offers[_own_side()].find(_uid_at(point))
	if own != null:
		player.queue_trade(TradeCommand.take_back(own))
	elif accept_rect().has_point(point):
		if _session.accepted[_own_side()]:
			player.queue_trade(TradeCommand.reconsider())
		elif _session.can_accept():
			player.queue_trade(TradeCommand.accept(_session.revision))
			confirm_sound.play_flat(self)
		else:
			deny_sound.play_flat(self)
	elif cancel_rect().has_point(point):
		player.queue_trade(TradeCommand.cancel())


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if _session == null:
		return
	var box: Rect2 = rect()
	draw_rect(box, back_color)
	draw_rect(box, line_color, false, 1.0)
	var own: int = _own_side()
	_draw_offer(1 - own, "%s offers" % _session.sides[1 - own].username)
	_draw_offer(own, "You offer")
	_draw_button(accept_rect(), _accept_text(), _session.accepted[own], _session.can_accept())
	_draw_button(cancel_rect(), "Cancel", false, true)


func _draw_offer(side: int, title: String) -> void:
	var area: Rect2 = offer_rect(side)
	PixelFont.draw(self, area.position + Vector2(0.0, -4.0), title, text_color)
	if _session.accepted[side]:
		PixelFont.draw_right(self, Vector2(area.end.x, area.position.y - 4.0), "accepted", StatIcon.GLOOP)
	ItemTile.draw_cells(self, area.position, TradeSession.OFFER_SIZE, CELL)
	var offer: InventoryGrid = _session.offers[side]
	for item: ItemInstance in offer.items():
		var tile: Rect2 = Rect2(area.position + Vector2(offer.cell_of(item)) * CELL, Vector2(item.data.grid_size * CELL))
		ItemTile.draw(self, item, tile, player, icons, CELL, item == panel.hovered_item())
	if _session.accepted[side]:
		draw_rect(area.grow(1.0), StatIcon.GLOOP, false, 1.0)


func _draw_button(area: Rect2, text: String, is_on: bool, is_enabled: bool) -> void:
	var is_lit: bool = is_enabled and area.has_point(get_local_mouse_position())
	draw_rect(area, accepted_color if is_on else (lit_color if is_lit else button_color))
	PixelFont.draw_centered(self, area.position + Vector2(area.size.x * 0.5, 12.0), text, text_color if is_enabled or is_on else faint_color)


func _accept_text() -> String:
	if _session.accepted[_own_side()]:
		return "Accepted"
	if _session.lock_left > 0.0:
		return "Wait %.1f" % _session.lock_left
	return "Accept"


func _uid_at(point: Vector2) -> int:
	var item: ItemInstance = item_at(point)
	return item.uid if item != null else 0


func _own_side() -> int:
	return _session.side_of(player) if _session != null else 0


func _on_session_changed(session: TradeSession) -> void:
	_session = session
	visible = session != null
	queue_redraw()

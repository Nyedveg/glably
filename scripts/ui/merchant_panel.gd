class_name MerchantPanel
extends Control
## One of a merchant's two trades beside the inventory, as chosen in [MerchantDialogue]: bartering
## shows each swap with what it wants and what it gives, combining a box to trade three items of one
## tier up. Clicks become [MerchantCommand]s. Gets its input from [InventoryPanel], so that items can be
## dragged here. Items put into the box stay in the bag until the trade.

enum Mode { BARTER, COMBINE }

## What each mode says under the merchant's name.
const MODE_LINES: Array[String] = ["Barter: all of these for that one.", "Combine: three of one tier for one of the next."]

const CELL: int = 24
const PADDING: float = 8.0
const WIDTH: float = 200.0
const TITLE_HEIGHT: float = 14.0
const ROW_HEIGHT: float = 30.0
const BUTTON_SIZE: Vector2 = Vector2(40.0, 18.0)
## Between the wanted items, and before what is given.
const STEP: float = 30.0

@export var panel: InventoryPanel
@export var icons: ItemIcons
@export var back_color: Color = Color(0.12, 0.10, 0.21, 0.97)
@export var line_color: Color = Color(0.36, 0.33, 0.54)
@export var button_color: Color = Color(0.22, 0.20, 0.36)
@export var lit_color: Color = Color(0.36, 0.40, 0.66)
@export var ready_color: Color = Color(0.32, 0.62, 0.30)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
@export var faint_color: Color = Color(0.62, 0.62, 0.80)
## A swap or combine that goes through, and a click on one that cannot.
@export var confirm_sound: ChipSound = preload("res://resources/sounds/confirm.tres")
@export var deny_sound: ChipSound = preload("res://resources/sounds/deny.tres")

var player: Player
## Whose offers are shown, or null.
var merchant: Merchant
var mode: Mode = Mode.BARTER
## Items in the box to trade up, from the bag.
var picked: Array[ItemInstance] = []

## Pictures of what offers want and give, made once: "w<offer>_<part>" and "g<offer>".
var _copies: Dictionary[String, ItemInstance] = {}


func bind(new_player: Player) -> void:
	player = new_player


## Shows one of the trades of a merchant, or hides the panel for null.
func show_merchant(new_merchant: Merchant, new_mode: Mode = Mode.BARTER) -> void:
	merchant = new_merchant
	mode = new_mode
	picked.clear()
	_copies.clear()
	visible = merchant != null
	if merchant != null:
		for i: int in merchant.offers.size():
			var offer: MerchantOffer = merchant.offers[i]
			for j: int in offer.wants.size():
				var part: OfferPart = offer.wants[j]
				var wanted: ItemInstance = ItemInstance.create(part.item, part.lowest if part.lowest != null else ItemQuality.lowest())
				wanted.count = part.count
				_copies["w%d_%d" % [i, j]] = wanted
			_copies["g%d" % i] = ItemInstance.create(offer.gives, offer.gives_quality)
	queue_redraw()


## Returns true while a merchant's offers are shown.
func is_shown() -> bool:
	return visible and merchant != null


## Area of the panel on the screen.
func rect() -> Rect2:
	var height: float = PADDING * 2.0 + TITLE_HEIGHT + _lines().size() * PixelFont.LINE + 4.0
	if mode == Mode.BARTER:
		height += merchant.offers.size() * ROW_HEIGHT if merchant != null else 0.0
	else:
		height += CELL + 4.0
	return Rect2(Vector2(panel.origin().x - WIDTH - 5.0, (size.y - height) * 0.5).floor(), Vector2(WIDTH, height))


## Returns true if a point of the screen is on the panel.
func contains(point: Vector2) -> bool:
	return is_shown() and rect().has_point(point)


## Cell of the [param part]-th wanted item of an offer.
func want_rect(offer: int, part: int) -> Rect2:
	return Rect2(Vector2(rect().position.x + PADDING + part * STEP, _offer_top(offer)), Vector2.ONE * CELL)


## Cell of what an offer gives.
func gives_rect(offer: int) -> Rect2:
	var after: int = merchant.offers[offer].wants.size()
	return Rect2(Vector2(rect().position.x + PADDING + after * STEP + 16.0, _offer_top(offer)), Vector2.ONE * CELL)


## The button that takes an offer.
func swap_rect(offer: int) -> Rect2:
	return Rect2(Vector2(rect().end.x - PADDING - BUTTON_SIZE.x, _offer_top(offer) + 3.0), BUTTON_SIZE)


## One of the three cells of the box to trade up.
func box_rect(index: int) -> Rect2:
	return Rect2(Vector2(rect().position.x + PADDING + index * (CELL + 4), _box_top()), Vector2.ONE * CELL)


## The button that trades up what is in the box.
func trade_up_rect() -> Rect2:
	return Rect2(Vector2(rect().end.x - PADDING - BUTTON_SIZE.x, _box_top() + 3.0), BUTTON_SIZE)


## Returns the item shown at a point of the screen, or null.
func item_at(point: Vector2) -> ItemInstance:
	var found: Array = _found_at(point)
	return found[0] if not found.is_empty() else null


## Where the item at a point is drawn, or an empty rect.
func rect_at(point: Vector2) -> Rect2:
	var found: Array = _found_at(point)
	return found[1] if not found.is_empty() else Rect2()


## Puts an item of the bag into the box to trade up. Returns false if it cannot go there.
func pick(item: ItemInstance) -> bool:
	if not is_shown() or mode != Mode.COMBINE or item in picked or picked.size() >= MerchantCommand.TRADE_UP_COUNT:
		return false
	if player.inventory.bag.find(item.uid) == null or item.data is ConsumableData:
		return false
	picked.append(item)
	return true


## Reacts to a click at a point of the screen.
func click(point: Vector2) -> void:
	if not is_shown():
		return
	if mode == Mode.BARTER:
		for i: int in merchant.offers.size():
			if not swap_rect(i).has_point(point):
				continue
			if merchant.can_offer(player, i):
				player.queue_merchant(MerchantCommand.take_offer(merchant, i))
				confirm_sound.play_flat(self)
			else:
				deny_sound.play_flat(self)
		return
	for i: int in range(picked.size() - 1, -1, -1):
		if box_rect(i).has_point(point):
			picked.remove_at(i)
	if not trade_up_rect().has_point(point):
		return
	if Merchant.trade_up_problem(picked).is_empty():
		player.queue_merchant(MerchantCommand.trade_up(merchant, picked))
		picked.clear()
		confirm_sound.play_flat(self)
	else:
		deny_sound.play_flat(self)


func _process(_delta: float) -> void:
	if not is_shown():
		return
	# What left the bag cannot be traded up.
	for i: int in range(picked.size() - 1, -1, -1):
		if player.inventory.bag.find(picked[i].uid) == null:
			picked.remove_at(i)
	queue_redraw()


func _draw() -> void:
	if not is_shown():
		return
	var box: Rect2 = rect()
	draw_rect(box, back_color)
	draw_rect(box, line_color, false, 1.0)
	var y: float = box.position.y + PADDING + 9.0
	PixelFont.draw(self, Vector2(box.position.x + PADDING, y), merchant.display_name, ItemCardView.HEADING)
	y += TITLE_HEIGHT - 2.0
	for line: String in _lines():
		PixelFont.draw(self, Vector2(box.position.x + PADDING, y), line, faint_color)
		y += PixelFont.LINE
	if mode == Mode.BARTER:
		for i: int in merchant.offers.size():
			_draw_offer(i)
		return
	for i: int in MerchantCommand.TRADE_UP_COUNT:
		var cell: Rect2 = box_rect(i)
		ItemTile.draw_cells(self, cell.position, Vector2i.ONE, CELL)
		if i < picked.size():
			ItemTile.draw(self, picked[i], cell, player, icons, CELL, cell.has_point(get_local_mouse_position()))
	var can_trade: bool = Merchant.trade_up_problem(picked).is_empty()
	var after: Rect2 = box_rect(MerchantCommand.TRADE_UP_COUNT - 1)
	_draw_arrow(Vector2(after.end.x + 6.0, after.get_center().y))
	if can_trade:
		var next: ItemQuality = ItemQuality.all()[picked[0].quality.rank + 1]
		TierMark.draw(self, next, Vector2(after.end.x + 16.0, after.get_center().y - 4.0), 10.0, next.color)
	_draw_button(trade_up_rect(), "Combine", can_trade)


func _draw_offer(index: int) -> void:
	var offer: MerchantOffer = merchant.offers[index]
	var mouse: Vector2 = get_local_mouse_position()
	for j: int in offer.wants.size():
		var cell: Rect2 = want_rect(index, j)
		ItemTile.draw_cells(self, cell.position, Vector2i.ONE, CELL)
		ItemTile.draw(self, _copies["w%d_%d" % [index, j]], cell, player, icons, CELL, cell.has_point(mouse))
	var gives: Rect2 = gives_rect(index)
	_draw_arrow(Vector2(gives.position.x - 11.0, gives.get_center().y))
	ItemTile.draw_cells(self, gives.position, Vector2i.ONE, CELL)
	ItemTile.draw(self, _copies["g%d" % index], gives, player, icons, CELL, gives.has_point(mouse))
	_draw_button(swap_rect(index), "Swap", merchant.can_offer(player, index))


## A small arrow pointing right, from what is given to what is got.
func _draw_arrow(left_middle: Vector2) -> void:
	var tip: Vector2 = left_middle.floor() + Vector2(7.0, 0.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5.0, -4.0), tip + Vector2(-5.0, 4.0)]), faint_color)


func _draw_button(area: Rect2, text: String, is_enabled: bool) -> void:
	var is_lit: bool = is_enabled and area.has_point(get_local_mouse_position())
	draw_rect(area, lit_color if is_lit else (ready_color if is_enabled else button_color))
	PixelFont.draw_centered(self, area.position + Vector2(area.size.x * 0.5, 12.0), text, text_color if is_enabled else faint_color)


## What the mode says, wrapped to the panel.
func _lines() -> PackedStringArray:
	return PixelFont.wrap(MODE_LINES[mode], WIDTH - PADDING * 2.0)


func _offer_top(offer: int) -> float:
	return rect().position.y + PADDING + TITLE_HEIGHT + _lines().size() * PixelFont.LINE + 4.0 + offer * ROW_HEIGHT


func _box_top() -> float:
	return _offer_top(0)


## The item at a point and where it is drawn, or nothing.
func _found_at(point: Vector2) -> Array:
	if not contains(point):
		return []
	if mode == Mode.BARTER:
		for i: int in merchant.offers.size():
			for j: int in merchant.offers[i].wants.size():
				if want_rect(i, j).has_point(point):
					return [_copies["w%d_%d" % [i, j]], want_rect(i, j)]
			if gives_rect(i).has_point(point):
				return [_copies["g%d" % i], gives_rect(i)]
		return []
	for i: int in picked.size():
		if box_rect(i).has_point(point):
			return [picked[i], box_rect(i)]
	return []

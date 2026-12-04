class_name MerchantPanel
extends Control
## One of a merchant's trades beside the inventory, as chosen in [MerchantDialogue]: bartering
## shows each swap with what it wants and what it gives; combining a box for six pieces of gear and what
## they may become, with the chances, and then a wheel that spins to the tier that came; melting a box of
## items and the letters they give; tempering one item, what it becomes and the letters that costs. Clicks
## become [MerchantCommand]s. Gets its input from [InventoryPanel], so that items can be dragged here. Items
## put into a box stay in the bag until the trade.

enum Mode { BARTER, COMBINE, MELT, TEMPER }

## What each mode says under the merchant's name.
const MODE_LINES: Array[String] = [
	"Barter: all of these for that one.",
	"Combine: six pieces of gear, of any tiers, for one better than their average.",
	"Melt: an item into the letter of its tier. Relics and a boss's items give Ω letters, legendary items Ψ letters.",
	"Temper: one item a tier higher, for letters of that tier.",
]
## Items each box holds.
const BOX_SIZES: Array[int] = [0, MerchantCommand.TRADE_UP_COUNT, 6, 1]
const BUTTON_TEXTS: Array[String] = ["Swap", "Combine", "Melt", "Temper"]

const CELL: int = 24
const PADDING: float = 8.0
const WIDTH: float = 200.0
const TITLE_HEIGHT: float = 14.0
const ROW_HEIGHT: float = 30.0
const BUTTON_SIZE: Vector2 = Vector2(48.0, 18.0)
## Between the wanted items, and before what is given.
const STEP: float = 30.0
## The wheel: its slices, its radius, how long it spins and how many whole turns, and how long the new item
## is shown in its middle once it stops.
const SLICES: int = 12
const WHEEL_RADIUS: float = 44.0
const SPIN_TIME: float = 3.5
const TURNS: int = 4
const REVEAL_TIME: float = 1.6
## A combine that has not come back by then failed: the wheel is put away.
const WAIT_TIME: float = 1.0

@export var panel: InventoryPanel
@export var icons: ItemIcons
@export var back_color: Color = Color(0.12, 0.10, 0.21, 0.97)
@export var line_color: Color = Color(0.36, 0.33, 0.54)
@export var button_color: Color = Color(0.22, 0.20, 0.36)
@export var lit_color: Color = Color(0.36, 0.40, 0.66)
@export var ready_color: Color = Color(0.32, 0.62, 0.30)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
@export var faint_color: Color = Color(0.62, 0.62, 0.80)
@export var short_color: Color = Color(0.95, 0.42, 0.38)
## A swap or combine that goes through, and a click on one that cannot.
@export var confirm_sound: ChipSound = preload("res://resources/sounds/confirm.tres")
@export var deny_sound: ChipSound = preload("res://resources/sounds/deny.tres")
## Every slice the wheel's pointer passes, and the better tier coming out of it.
@export var tick_sound: ChipSound = preload("res://resources/sounds/menu_move.tres")
@export var win_sound: ChipSound = preload("res://resources/sounds/level_up.tres")

var player: Player
## Whose offers are shown, or null.
var merchant: Merchant
var mode: Mode = Mode.BARTER
## Items in the box, from the bag.
var picked: Array[ItemInstance] = []
## What the wheel spins to: not drawn in the bag until it stops (see [InventoryPanel]). Null otherwise.
var spinning_to: ItemInstance

## Pictures of what offers want and give, made once: "w<offer>_<part>" and "g<offer>"; and of what the box
## would give or cost: "m<index>" melted, "t" tempered, "p<index>" the price.
var _copies: Dictionary[String, ItemInstance] = {}
## The odds of the six combined last, kept for the wheel while the trade waits for its tick.
var _odds: Dictionary[ItemQuality, float] = {}
var _slices: Array[ItemQuality] = []
var _is_waiting: bool = false
var _waited: float = 0.0
## Seconds the wheel has spun, -1 while it stands; where it stops, in turns of the wheel.
var _spun: float = -1.0
var _stop_at: float = 0.0
var _reveal_left: float = 0.0
var _last_slice: int = 0


func bind(new_player: Player) -> void:
	player = new_player


## Shows one of the trades of a merchant, or hides the panel for null.
func show_merchant(new_merchant: Merchant, new_mode: Mode = Mode.BARTER) -> void:
	if merchant != null and merchant.combined.is_connected(_on_combined):
		merchant.combined.disconnect(_on_combined)
	merchant = new_merchant
	mode = new_mode
	picked.clear()
	_copies.clear()
	_stop_wheel()
	visible = merchant != null
	if merchant != null:
		merchant.combined.connect(_on_combined)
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


## Returns true from a combine's click until the wheel has stopped and shown what came.
func is_spinning() -> bool:
	return _is_waiting or _spun >= 0.0 or _reveal_left > 0.0


## The tiers of the wheel's slices, from the one under the pointer at the start, clockwise.
func wheel_slices() -> Array[ItemQuality]:
	return _slices


## The slice under the pointer now.
func slice_under_pointer() -> int:
	return posmod(floori(_angle() * SLICES), SLICES)


## Area of the panel on the screen.
func rect() -> Rect2:
	var height: float = PADDING * 2.0 + TITLE_HEIGHT + _lines().size() * PixelFont.LINE + 4.0
	if mode == Mode.BARTER:
		height += merchant.offers.size() * ROW_HEIGHT if merchant != null else 0.0
	elif mode == Mode.COMBINE and is_spinning():
		height += WHEEL_RADIUS * 2.0 + 16.0
	else:
		height += CELL + 6.0 + BUTTON_SIZE.y + (CELL + 14.0 if mode != Mode.COMBINE else 0.0)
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


## One of the cells of the box.
func box_rect(index: int) -> Rect2:
	return Rect2(Vector2(rect().position.x + PADDING + index * (CELL + 4), _box_top()), Vector2.ONE * CELL)


## The cell of what tempering makes, beside the box's one cell.
func tempered_rect() -> Rect2:
	return Rect2(Vector2(rect().position.x + PADDING + CELL + 20.0, _box_top()), Vector2.ONE * CELL)


## One of the cells under the box: the letters each item melts into, or the letters tempering costs.
func result_rect(index: int) -> Rect2:
	return Rect2(Vector2(rect().position.x + PADDING + index * (CELL + 4), _box_top() + CELL + 14.0), Vector2.ONE * CELL)


## The button under the box that combines, melts or tempers what is in it.
func trade_up_rect() -> Rect2:
	var below: float = CELL + 6.0 + (CELL + 14.0 if mode != Mode.COMBINE else 0.0)
	return Rect2(Vector2(rect().end.x - PADDING - BUTTON_SIZE.x, _box_top() + below), BUTTON_SIZE)


## Returns the item shown at a point of the screen, or null.
func item_at(point: Vector2) -> ItemInstance:
	var found: Array = _found_at(point)
	return found[0] if not found.is_empty() else null


## Where the item at a point is drawn, or an empty rect.
func rect_at(point: Vector2) -> Rect2:
	var found: Array = _found_at(point)
	return found[1] if not found.is_empty() else Rect2()


## Puts an item of the bag into the box. Returns false if it cannot go there. Tempering holds one item:
## another takes its place.
func pick(item: ItemInstance) -> bool:
	if not is_shown() or mode == Mode.BARTER or item in picked or is_spinning():
		return false
	if player.inventory.bag.find(item.uid) == null:
		return false
	if mode == Mode.COMBINE and item.data is ConsumableData:
		return false
	if mode != Mode.COMBINE and not Merchant.smith_problem(item).is_empty():
		return false
	if mode == Mode.TEMPER:
		picked.clear()
	if picked.size() >= BOX_SIZES[mode]:
		return false
	picked.append(item)
	_refresh_copies()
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
	if is_spinning():
		return
	for i: int in range(picked.size() - 1, -1, -1):
		if box_rect(i).has_point(point):
			picked.remove_at(i)
			_refresh_copies()
	if not trade_up_rect().has_point(point):
		return
	if not can_trade():
		deny_sound.play_flat(self)
		return
	match mode:
		Mode.COMBINE:
			_odds = Merchant.combine_odds(picked)
			_slices = slices_for(_odds)
			_is_waiting = true
			_waited = 0.0
			player.queue_merchant(MerchantCommand.trade_up(merchant, picked))
		Mode.MELT:
			for item: ItemInstance in picked:
				player.queue_merchant(MerchantCommand.melt(merchant, item))
		Mode.TEMPER:
			player.queue_merchant(MerchantCommand.temper(merchant, picked[0]))
	picked.clear()
	_refresh_copies()
	confirm_sound.play_flat(self)


## Returns true if the box's button would go through.
func can_trade() -> bool:
	match mode:
		Mode.COMBINE:
			return Merchant.trade_up_problem(picked).is_empty()
		Mode.MELT:
			return not picked.is_empty()
		Mode.TEMPER:
			return picked.size() == 1 and Merchant.temper_problem(picked[0]).is_empty() and not merchant.letters_for(player, merchant.temper_price(picked[0])).is_empty()
	return false


## The wheel's slices for some odds: as many of each tier as its share of [constant SLICES], at least one,
## spread round the wheel as evenly as they go.
static func slices_for(odds: Dictionary[ItemQuality, float]) -> Array[ItemQuality]:
	var tiers: Array[ItemQuality] = odds.keys()
	var counts: Array[int] = []
	for tier: ItemQuality in tiers:
		counts.append(maxi(roundi(odds[tier] * SLICES), 1))
	var most: int = counts.find(counts.max())
	counts[most] += SLICES - counts.reduce(func(sum: int, count: int) -> int: return sum + count, 0)
	var placed: Array[int] = []
	placed.resize(tiers.size())
	placed.fill(0)
	var slices: Array[ItemQuality] = []
	for i: int in SLICES:
		var behind: int = 0
		for t: int in tiers.size():
			if counts[t] * (i + 1) - placed[t] * SLICES > counts[behind] * (i + 1) - placed[behind] * SLICES:
				behind = t
		placed[behind] += 1
		slices.append(tiers[behind])
	return slices


func _process(delta: float) -> void:
	if not is_shown():
		return
	# What left the bag cannot be traded.
	var lost: bool = false
	for i: int in range(picked.size() - 1, -1, -1):
		if player.inventory.bag.find(picked[i].uid) == null:
			picked.remove_at(i)
			lost = true
	if lost:
		_refresh_copies()
	if _is_waiting:
		_waited += delta
		if _waited > WAIT_TIME:
			_stop_wheel()
	elif _spun >= 0.0:
		_spun = minf(_spun + delta, SPIN_TIME)
		var under: int = slice_under_pointer()
		if under != _last_slice:
			_last_slice = under
			tick_sound.play_flat(self, 1.0 + 0.4 * _spun / SPIN_TIME)
		if _spun >= SPIN_TIME:
			_spun = -1.0
			_reveal_left = REVEAL_TIME
			var best: bool = _odds.size() > 1 and spinning_to != null and spinning_to.quality == _odds.keys().back()
			(win_sound if best else confirm_sound).play_flat(self)
	elif _reveal_left > 0.0:
		_reveal_left -= delta
		if _reveal_left <= 0.0:
			_stop_wheel()
	queue_redraw()


## The six became one: the wheel spins to a slice of its tier, somewhere inside it.
func _on_combined(by: Player, item: ItemInstance) -> void:
	if by != player or not _is_waiting:
		return
	_is_waiting = false
	spinning_to = item
	var won: Array[int] = []
	for i: int in _slices.size():
		if _slices[i] == item.quality:
			won.append(i)
	var target: int = won[randi() % won.size()] if not won.is_empty() else 0
	# Only looks: where inside its slice the pointer stops.
	_stop_at = TURNS + (target + randf_range(0.15, 0.85)) / SLICES
	_spun = 0.0
	_last_slice = 0


func _stop_wheel() -> void:
	_is_waiting = false
	_spun = -1.0
	_reveal_left = 0.0
	spinning_to = null


## How far the wheel has turned under the pointer, in turns: fast at first, slowing to a stop.
func _angle() -> float:
	if _spun < 0.0:
		return _stop_at if _reveal_left > 0.0 else 0.0
	var share: float = _spun / SPIN_TIME
	return _stop_at * (1.0 - pow(1.0 - share, 3.0))


## Makes the pictures of what the box gives or costs.
func _refresh_copies() -> void:
	for key: String in _copies.keys():
		if not key.begins_with("w") and not key.begins_with("g"):
			_copies.erase(key)
	if mode == Mode.MELT:
		for i: int in picked.size():
			_copies["m%d" % i] = merchant.melted(picked[i])
	elif mode == Mode.TEMPER and picked.size() == 1 and Merchant.temper_problem(picked[0]).is_empty():
		var raised: ItemInstance = ItemInstance.create(picked[0].data, ItemQuality.all()[picked[0].quality.rank + 1])
		raised.pattern = picked[0].pattern
		raised.version = picked[0].version
		_copies["t"] = raised
		var price: Array[ItemInstance] = merchant.temper_price(picked[0])
		for i: int in price.size():
			_copies["p%d" % i] = price[i]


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
	if mode == Mode.COMBINE and is_spinning():
		_draw_wheel(Vector2(box.get_center().x, _box_top() + WHEEL_RADIUS + 4.0))
		return
	var mouse: Vector2 = get_local_mouse_position()
	for i: int in BOX_SIZES[mode]:
		var cell: Rect2 = box_rect(i)
		ItemTile.draw_cells(self, cell.position, Vector2i.ONE, CELL)
		if i < picked.size():
			ItemTile.draw(self, picked[i], cell, player, icons, CELL, cell.has_point(mouse))
	match mode:
		Mode.COMBINE:
			_draw_combine()
		Mode.MELT:
			for i: int in picked.size():
				ItemTile.draw(self, _copies["m%d" % i], result_rect(i), player, icons, CELL, result_rect(i).has_point(mouse))
			if not picked.is_empty():
				_draw_arrow_down(result_rect(0).position + Vector2(CELL * 0.5, -7.0))
		Mode.TEMPER:
			_draw_temper(mouse)
	_draw_button(trade_up_rect(), BUTTON_TEXTS[mode], can_trade())


func _draw_combine() -> void:
	var line: Vector2 = Vector2(rect().position.x + PADDING, trade_up_rect().get_center().y)
	if can_trade():
		_draw_arrow(line)
		var x: float = line.x + 12.0
		var odds: Dictionary[ItemQuality, float] = Merchant.combine_odds(picked)
		for tier: ItemQuality in odds:
			var chance: String = "%d%%" % roundi(odds[tier] * 100.0)
			PixelFont.draw(self, Vector2(x, line.y + 4.0), chance, text_color)
			x += PixelFont.width_of(chance) + 4.0
			TierMark.draw(self, tier, Vector2(x, line.y), 9.0, tier.color)
			x += TierMark.width_of(tier, 9.0) + 8.0
	elif not picked.is_empty():
		PixelFont.draw(self, line + Vector2(0.0, 4.0), Merchant.trade_up_problem(picked), faint_color)


func _draw_temper(mouse: Vector2) -> void:
	if picked.is_empty():
		return
	var problem: String = Merchant.temper_problem(picked[0])
	if not problem.is_empty():
		PixelFont.draw(self, Vector2(tempered_rect().position.x, tempered_rect().get_center().y + 4.0), problem, faint_color)
		return
	_draw_arrow(Vector2(tempered_rect().position.x - 13.0, tempered_rect().get_center().y))
	ItemTile.draw_cells(self, tempered_rect().position, Vector2i.ONE, CELL)
	ItemTile.draw(self, _copies["t"], tempered_rect(), player, icons, CELL, tempered_rect().has_point(mouse))
	var price: Array[ItemInstance] = merchant.temper_price(picked[0])
	var owned: Array[int] = merchant.letters_owned(player, price)
	for i: int in price.size():
		var cell: Rect2 = result_rect(i)
		ItemTile.draw(self, _copies["p%d" % i], cell, player, icons, CELL, cell.has_point(mouse))
		PixelFont.draw_centered(self, Vector2(cell.get_center().x, cell.end.y + 9.0), "%d/%d" % [owned[i], price[i].count], text_color if owned[i] >= price[i].count else short_color)


## The wheel: its slices in their tiers' colours with their marks, the pointer on top, and once it stops
## the new item in its middle.
func _draw_wheel(middle: Vector2) -> void:
	var turned: float = _angle()
	for i: int in _slices.size():
		# Slice i lies under the pointer (straight up) when the wheel has turned (i + 0.5) / SLICES.
		var from: float = -PI * 0.5 + TAU * (float(i) / SLICES - turned)
		var points: PackedVector2Array = [middle]
		for step: int in 5:
			points.append(middle + Vector2.from_angle(from + TAU / SLICES * step / 4.0) * WHEEL_RADIUS)
		var color: Color = _slices[i].color.darkened(0.15 if i % 2 == 0 else 0.35)
		draw_colored_polygon(points, color)
		draw_polyline(points + PackedVector2Array([middle]), TierMark.OUTLINE, 1.0)
		var mark: Vector2 = middle + Vector2.from_angle(from + TAU / SLICES * 0.5) * WHEEL_RADIUS * 0.7
		TierMark.draw(self, _slices[i], mark - Vector2(TierMark.width_of(_slices[i], 7.0) * 0.5, 0.0), 7.0, _slices[i].color.lightened(0.4))
	draw_arc(middle, WHEEL_RADIUS, 0.0, TAU, 48, TierMark.OUTLINE, 2.0)
	var tip: Vector2 = middle + Vector2(0.0, -WHEEL_RADIUS + 6.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5.0, -10.0), tip + Vector2(5.0, -10.0)]), text_color)
	draw_polyline(PackedVector2Array([tip, tip + Vector2(-5.0, -10.0), tip + Vector2(5.0, -10.0), tip]), TierMark.OUTLINE, 1.0)
	if _reveal_left > 0.0 and spinning_to != null:
		var cell: Rect2 = Rect2((middle - Vector2.ONE * CELL * 0.5).floor(), Vector2.ONE * CELL)
		draw_rect(cell.grow(3.0), back_color)
		ItemTile.draw_cells(self, cell.position, Vector2i.ONE, CELL)
		ItemTile.draw(self, spinning_to, cell, player, icons, CELL, true)
	else:
		draw_circle(middle, 6.0, back_color)
		draw_arc(middle, 6.0, 0.0, TAU, 16, line_color, 1.0)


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
	_draw_button(swap_rect(index), BUTTON_TEXTS[Mode.BARTER], merchant.can_offer(player, index))


## A small arrow pointing right, from what is given to what is got.
func _draw_arrow(left_middle: Vector2) -> void:
	var tip: Vector2 = left_middle.floor() + Vector2(7.0, 0.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5.0, -4.0), tip + Vector2(-5.0, 4.0)]), faint_color)


## A small arrow pointing down, from the box to what it melts into.
func _draw_arrow_down(top_middle: Vector2) -> void:
	var tip: Vector2 = top_middle.floor() + Vector2(0.0, 5.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-4.0, -5.0), tip + Vector2(4.0, -5.0)]), faint_color)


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
	if is_spinning():
		return []
	for i: int in picked.size():
		if box_rect(i).has_point(point):
			return [picked[i], box_rect(i)]
	if _copies.has("t") and tempered_rect().has_point(point):
		return [_copies["t"], tempered_rect()]
	for i: int in BOX_SIZES[mode]:
		for key: String in ["m%d" % i, "p%d" % i]:
			if _copies.has(key) and result_rect(i).has_point(point):
				return [_copies[key], result_rect(i)]
	return []

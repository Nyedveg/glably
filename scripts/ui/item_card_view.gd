class_name ItemCardView
extends RefCounted
## Draws an [ItemCard]: what it is at the top, then one line per value with its change beside it (a
## weapon's damage large, with what each attribute adds beside it), then
## buttons, parts with titles (attacks of pets), effects, the set, who can wear it, the description, what it
## grows with and the gear score. The same order on every card: numbers first, words last. A detailed card has the long form of
## its abilities ([member ItemCard.details]) instead of the short one.

const WIDTH: float = 158.0
const PADDING: float = 7.0
const PORTRAIT: int = 36
const LINE: float = 11.0
## A large value, like a weapon's damage, takes at least this much.
const LARGE_LINE: float = 20.0
## Where the parts beside a large value start.
const PARTS_LEFT: float = 62.0
const TEXT_LINE: float = 10.0
const GAP: float = 5.0
const TAB_HEIGHT: float = 12.0
## Room for changes at the right.
const CHANGE_WIDTH: float = 30.0
const MARK_SIZE: float = 12.0
const ARROW_SIZE: float = 9.0
const ARROW_GAP: float = 2.0

const BACK: Color = Color(0.13, 0.11, 0.22, 0.97)
## Behind things the own class cannot wear.
const BACK_UNUSABLE: Color = Color(0.31, 0.08, 0.11, 0.97)
const LINE_COLOR: Color = Color(0.36, 0.33, 0.54)
const LINE_UNUSABLE: Color = Color(0.58, 0.20, 0.22)
const TEXT: Color = Color(0.95, 0.96, 1.0)
const LABEL: Color = Color(0.74, 0.75, 0.90)
const FAINT: Color = Color(0.56, 0.56, 0.74)
const BETTER: Color = Color(0.50, 0.92, 0.48)
const WORSE: Color = Color(1.0, 0.45, 0.45)
const HEADING: Color = Color(0.98, 0.83, 0.42)
const ARROWS: Color = Color(0.75, 0.90, 1.0)


## Draws a card with its upper left corner at a point. [param tab] is written above it. Returns the
## height used.
static func draw(canvas: CanvasItem, card: ItemCard, corner: Vector2, icons: ItemIcons, tab: String = "", is_detailed: bool = false) -> float:
	var height: float = height_of(card, is_detailed)
	var back: Color = BACK if card.is_usable else BACK_UNUSABLE
	var line: Color = LINE_COLOR if card.is_usable else LINE_UNUSABLE
	if not tab.is_empty():
		var width: float = PixelFont.width_of(tab) + 10.0
		box(canvas, Rect2(corner + Vector2(6.0, -TAB_HEIGHT), Vector2(width, TAB_HEIGHT + 4.0)), back, line, 3)
	box(canvas, Rect2(corner, Vector2(WIDTH, height)), back, line, 4)
	if not tab.is_empty():
		canvas.draw_rect(Rect2(corner + Vector2(7.0, -1.0), Vector2(PixelFont.width_of(tab) + 8.0, 3.0)), back)
		PixelFont.draw(canvas, corner + Vector2(11.0, -2.0), tab, FAINT)
	_layout(canvas, card, corner, icons, false, is_detailed)
	return height


## Returns the height of a card.
static func height_of(card: ItemCard, is_detailed: bool = false) -> float:
	return _layout(null, card, Vector2.ZERO, null, false, is_detailed)


## Draws what a card says without picture, description and background. Returns the height used.
static func draw_compact(canvas: CanvasItem, card: ItemCard, corner: Vector2) -> float:
	return _layout(canvas, card, corner, null, true)


## Returns the height of a compact card.
static func compact_height_of(card: ItemCard) -> float:
	return _layout(null, card, Vector2.ZERO, null, true)


## Goes through the card from top to bottom. Without a canvas it only measures. Returns the height.
static func _layout(canvas: CanvasItem, card: ItemCard, corner: Vector2, icons: ItemIcons, is_compact: bool = false, is_detailed: bool = false) -> float:
	var y: float = _compact_header(canvas, card, corner) if is_compact else _header(canvas, card, corner, icons)
	if not card.rows.is_empty():
		y = _divider(canvas, card, corner, y)
		for row: ItemCard.Row in card.rows:
			y = _row(canvas, row, corner, y)
	var has_details: bool = is_detailed and not card.details.is_empty()
	# In the details each move stands above what it does.
	if not card.moves.is_empty() and not has_details:
		y = _divider(canvas, card, corner, y)
		for move: ItemCard.Move in card.moves:
			y = _move(canvas, move, corner, y)
	for section: ItemCard.Section in card.sections + (card.details if has_details else ([] as Array[ItemCard.Section])):
		y = _divider(canvas, card, corner, y)
		y = _move(canvas, section.move, corner, y) if section.move != null else _text_line(canvas, section.title, corner, y, HEADING)
		for row: ItemCard.Row in section.rows:
			# Nothing in a part is compared, so its values use the whole width.
			y = _row(canvas, row, corner, y, 0.0)
	# The details say what the moves do, in numbers.
	var says_all: bool = has_details and (card.item.data.effect == null or card.item.data.effect is MarkEffect)
	if not card.effect_lines.is_empty() and not says_all:
		y = _divider(canvas, card, corner, y)
		y = _text_line(canvas, "Special effect", corner, y, HEADING)
		for line: String in card.effect_lines:
			y = paragraph(canvas, line, corner, y, TEXT)
	if card.item_set != null:
		y = _divider(canvas, card, corner, y)
		y = _set_part(canvas, card, corner, y, is_compact)
	if not card.other_changes.is_empty():
		y = _divider(canvas, card, corner, y)
		y = _text_line(canvas, "Also, through sets", corner, y, HEADING)
		for row: ItemCard.Row in card.other_changes:
			y = _row(canvas, row, corner, y)
	# No room for it above the long form; the card and its tile are red for other classes anyway.
	if not card.class_text.is_empty() and not has_details:
		y = _divider(canvas, card, corner, y)
		y = _class_part(canvas, card, corner, y)
	if not is_compact and not card.item.data.description.is_empty():
		y = _divider(canvas, card, corner, y)
		y = paragraph(canvas, card.item.data.description, corner, y, FAINT)
	if not is_compact and card.gear_score > 0.0:
		y = _divider(canvas, card, corner, y)
		y = score_line(canvas, "Gear score", card.gear_score, corner + Vector2(PADDING, 0.0), WIDTH - PADDING * 2.0, y)
	return y + PADDING - 3.0


# --- Parts ---

static func _header(canvas: CanvasItem, card: ItemCard, corner: Vector2, icons: ItemIcons) -> float:
	var item: ItemInstance = card.item
	var left: float = PADDING + PORTRAIT + 7.0
	var mark_width: float = TierMark.width_of(item.quality, MARK_SIZE) if item.has_tier() else 0.0
	var room: float = WIDTH - left - PADDING - mark_width - 4.0
	var title: PackedStringArray = PixelFont.wrap(item.title(), room)
	if canvas != null:
		var portrait: Rect2 = Rect2(corner + Vector2(PADDING, PADDING), Vector2.ONE * PORTRAIT)
		canvas.draw_rect(portrait, Color(0.0, 0.0, 0.0, 0.28))
		canvas.draw_texture_rect(icons.get_portrait(item, PORTRAIT - 4), portrait.grow(-2.0), false)
		ItemFrame.draw(canvas, portrait, item, card.set_worn, 1.0)
		if item.has_tier():
			TierMark.draw(canvas, item.quality, corner + Vector2(WIDTH - PADDING - mark_width, PADDING + 8.0), MARK_SIZE, item.quality.color)
	var y: float = PADDING + 8.0
	for line: String in title:
		if canvas != null:
			ItemFrame.draw_text(canvas, item, line, corner + Vector2(left, y))
		y += TEXT_LINE + 1.0
	y += 1.0
	for line: String in PixelFont.wrap(card.kind_text, WIDTH - left - PADDING):
		if canvas != null:
			PixelFont.draw(canvas, corner + Vector2(left, y), line, LABEL)
		y += TEXT_LINE
	if not card.skin_text.is_empty():
		if canvas != null:
			PixelFont.draw(canvas, corner + Vector2(left, y), card.skin_text, HEADING if card.is_rare_skin else FAINT)
		y += TEXT_LINE
	return maxf(y - 4.0, PADDING + PORTRAIT + 4.0)


static func _compact_header(canvas: CanvasItem, card: ItemCard, corner: Vector2) -> float:
	var left: float = PADDING + (TierMark.width_of(card.item.quality, MARK_SIZE) + 4.0 if card.item.has_tier() else 0.0)
	if canvas != null:
		if card.item.has_tier():
			TierMark.draw(canvas, card.item.quality, corner + Vector2(PADDING, PADDING + 6.0), MARK_SIZE, card.item.quality.color)
		ItemFrame.draw_name(canvas, card.item, corner + Vector2(left, PADDING + 5.0))
		PixelFont.draw(canvas, corner + Vector2(left, PADDING + 16.0), card.kind_text, FAINT)
	return PADDING + 18.0


static func _row(canvas: CanvasItem, row: ItemCard.Row, corner: Vector2, y: float, change_room: float = CHANGE_WIDTH) -> float:
	if row.is_large:
		return _large_row(canvas, row, corner, y)
	if canvas != null:
		var baseline: float = y + 8.0
		StatIcon.draw(canvas, row.icon, corner + Vector2(PADDING, y + 1.0))
		PixelFont.draw(canvas, corner + Vector2(PADDING + 11.0, baseline), row.label, LABEL)
		var right: float = WIDTH - PADDING - change_room
		PixelFont.draw_right(canvas, corner + Vector2(right, baseline), row.value, TEXT)
		if not row.note.is_empty():
			PixelFont.draw_right(canvas, corner + Vector2(right - PixelFont.width_of(row.value) - 5.0, baseline), row.note, FAINT)
		_change(canvas, row, corner, baseline)
	return y + LINE


## A value drawn large, like a weapon's damage: its icon, the number at 16 px with its note ("x7")
## after it, beside it one line per part (icon, "×0.45", "(+9)"), and the change at the right.
static func _large_row(canvas: CanvasItem, row: ItemCard.Row, corner: Vector2, y: float) -> float:
	if canvas != null:
		StatIcon.draw(canvas, row.icon, corner + Vector2(PADDING, y + 5.0))
		var left: float = PADDING + 10.0
		PixelFont.draw(canvas, corner + Vector2(left, y + 15.0), row.value, TEXT, PixelFont.SIZE * 2)
		left += PixelFont.width_of(row.value, PixelFont.SIZE * 2) + 2.0
		if not row.note.is_empty():
			PixelFont.draw(canvas, corner + Vector2(left, y + 15.0), row.note, LABEL)
			left += PixelFont.width_of(row.note)
		# Parts start in one column on every card, unless the number is very long.
		var parts_left: float = maxf(PARTS_LEFT, left + 6.0)
		for i: int in row.parts.size():
			var part: ItemCard.Row = row.parts[i]
			var baseline: float = y + 8.0 + i * LINE
			StatIcon.draw(canvas, part.icon, corner + Vector2(parts_left, baseline - 7.0))
			PixelFont.draw(canvas, corner + Vector2(parts_left + 10.0, baseline), part.value, LABEL)
			PixelFont.draw_right(canvas, corner + Vector2(WIDTH - PADDING - CHANGE_WIDTH, baseline), part.note, TEXT)
		_change(canvas, row, corner, y + 8.0)
	return y + maxf(LARGE_LINE, row.parts.size() * LINE)


## The change of a row at the right, with its arrow.
static func _change(canvas: CanvasItem, row: ItemCard.Row, corner: Vector2, baseline: float) -> void:
	if row.change.is_empty():
		return
	var color: Color = BETTER if row.direction > 0 else WORSE
	var end: Vector2 = corner + Vector2(WIDTH - PADDING, baseline)
	PixelFont.draw_right(canvas, end, row.change, color)
	arrow(canvas, end - Vector2(PixelFont.width_of(row.change) + 5.0, 3.5), row.direction, color)


## What a button does: the button, its name, the damage, the gloop it costs (or costs each second).
static func _move(canvas: CanvasItem, move: ItemCard.Move, corner: Vector2, y: float) -> float:
	if canvas != null:
		var baseline: float = y + 8.0
		CommandArrows.draw_command(canvas, move.buttons, corner + Vector2(PADDING, y + 5.0), ARROW_SIZE, ARROW_GAP, ARROWS)
		var left: float = PADDING + CommandArrows.command_width(move.buttons, ARROW_SIZE, ARROW_GAP) + 4.0
		PixelFont.draw(canvas, corner + Vector2(left, baseline), move.title, LABEL)
		if move.tier != null:
			TierMark.draw(canvas, move.tier, corner + Vector2(left + PixelFont.width_of(move.title) + 4.0, baseline - 3.0), 7.0, move.tier.color)
		if not move.value.is_empty():
			var right: Vector2 = corner + Vector2(WIDTH - PADDING - CHANGE_WIDTH, baseline)
			PixelFont.draw_right(canvas, right, move.value, TEXT)
			StatIcon.draw_in(canvas, move.icon, right - Vector2(PixelFont.width_of(move.value) + 9.0, 7.0), StatIcon.OFFENCE)
		var cost: String = gloop_text(move)
		if not cost.is_empty():
			var end: Vector2 = corner + Vector2(WIDTH - PADDING, baseline)
			PixelFont.draw_right(canvas, end, cost, StatIcon.GLOOP)
			StatIcon.draw(canvas, &"max_gloop", end - Vector2(PixelFont.width_of(cost) + 9.0, 7.0))
	return y + LINE


## What a move costs, as written beside it: "9", or "9/s" for one that drains while held, or nothing.
static func gloop_text(move: ItemCard.Move) -> String:
	if move.gloop > 0.0:
		return str(roundi(move.gloop))
	if move.gloop_per_second > 0.0:
		return "%d/s" % roundi(move.gloop_per_second)
	return ""


static func _set_part(canvas: CanvasItem, card: ItemCard, corner: Vector2, y: float, is_compact: bool) -> float:
	if canvas != null:
		PixelFont.draw(canvas, corner + Vector2(PADDING, y + 8.0), "%s set" % card.item_set.display_name, HEADING)
		var total: int = card.item_set.pieces.size()
		PixelFont.draw_right(canvas, corner + Vector2(WIDTH - PADDING, y + 8.0), "%d of %d" % [card.set_worn, total], HEADING)
		for i: int in total:
			var dot: Vector2 = corner + Vector2(WIDTH - PADDING - PixelFont.width_of("%d of %d" % [card.set_worn, total]) - 6.0 - (total - 1 - i) * 6.0, y + 4.5)
			canvas.draw_circle(dot, 2.0, HEADING)
			if i >= card.set_worn:
				canvas.draw_circle(dot, 1.0, BACK)
	y += LINE
	if is_compact:
		return y
	for line: ItemCard.SetLine in card.set_lines:
		var color: Color = BETTER if line.is_active else FAINT
		if canvas != null and line.pieces > 0:
			PixelFont.draw(canvas, corner + Vector2(PADDING, y + 8.0), str(line.pieces), color)
		for text: String in PixelFont.wrap(line.text, WIDTH - PADDING * 2.0 - 9.0):
			if canvas != null:
				PixelFont.draw(canvas, corner + Vector2(PADDING + 9.0, y + 8.0), text, color)
			y += TEXT_LINE
	return y


static func _class_part(canvas: CanvasItem, card: ItemCard, corner: Vector2, y: float) -> float:
	var text: String = "Only for %s" % card.class_text
	if not card.is_usable:
		y = _text_line(canvas, "Not for your class", corner, y, WORSE)
	for line: String in PixelFont.wrap(text, WIDTH - PADDING * 2.0):
		y = _text_line(canvas, line, corner, y, LABEL)
	return y


# --- Helpers ---

static func _divider(canvas: CanvasItem, card: ItemCard, corner: Vector2, y: float) -> float:
	if canvas != null:
		var color: Color = LINE_COLOR if card.is_usable else LINE_UNUSABLE
		canvas.draw_rect(Rect2(corner + Vector2(PADDING, y + GAP - 1.0).floor(), Vector2(WIDTH - PADDING * 2.0, 1.0)), color)
	return y + GAP * 2.0 - 1.0


static func _text_line(canvas: CanvasItem, text: String, corner: Vector2, y: float, color: Color) -> float:
	if canvas != null:
		PixelFont.draw(canvas, corner + Vector2(PADDING, y + 8.0), text, color)
	return y + LINE


## Draws a gear score as a line: the label at the left, the number and the mark of its tier at the
## right of [param width]. Returns where the next line goes.
static func score_line(canvas: CanvasItem, label: String, score: float, left: Vector2, width: float, y: float) -> float:
	if canvas != null:
		var tier: ItemQuality = GearScore.tier_of(score)
		var number: String = str(roundi(score))
		var right: Vector2 = left + Vector2(width, y + 8.0)
		PixelFont.draw(canvas, left + Vector2(0.0, y + 8.0), label, LABEL)
		PixelFont.draw_right(canvas, right, number, tier.color)
		var mark: float = TierMark.width_of(tier, 8.0)
		TierMark.draw(canvas, tier, right - Vector2(PixelFont.width_of(number) + mark + 4.0, 3.5), 8.0, tier.color)
	return y + LINE


## Draws text wrapped to the width of a card, its [Keywords] in colour. Returns where the next line goes.
static func paragraph(canvas: CanvasItem, text: String, corner: Vector2, y: float, color: Color) -> float:
	for line: String in PixelFont.wrap(text, WIDTH - PADDING * 2.0):
		if canvas != null:
			Keywords.draw(canvas, corner + Vector2(PADDING, y + 8.0), line, color)
		y += TEXT_LINE
	return y


## Small triangle: up for better, down for worse. Also marks upgrades in the bag.
static func arrow(canvas: CanvasItem, center: Vector2, direction: int, color: Color) -> void:
	var middle: Vector2 = center.floor()
	for i: int in 3:
		var width: float = 1.0 + i * 2.0
		var row: float = float(i) if direction > 0 else float(2 - i)
		canvas.draw_rect(Rect2(middle + Vector2(-floorf(width * 0.5), row - 1.0), Vector2(width, 1.0)), color)


## Draws a box with rounded corners and a border.
static func box(canvas: CanvasItem, rect: Rect2, color: Color, border: Color, radius: int) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = false
	canvas.draw_style_box(style, rect)

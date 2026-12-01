class_name RecordsPage
extends RefCounted
## Draws the Stats page: level and what the character has done.

const TOP: float = 34.0
const LINE: float = 15.0
## Kinds of kills listed, the most killed first, and the line of the tallies.
const SHOWN_KINDS: int = 6
const TALLY_LINE: float = 11.0
## Width of a column of tiers, two side by side.
const TIER_COLUMN: float = 110.0


## Draws everything, with the upper left corner of the menu at 0.
static func draw(canvas: CanvasItem, player: Player) -> void:
	for row: CharacterSheet.Row in laid_out(player):
		StatsPage.draw_row(canvas, row, row.top)
	var progression: Progression = player.progression
	if progression.needed() > 0.0:
		var bar: Rect2 = Rect2(StatsPage.LABEL_X, TOP + 11.0, StatsPage.GEAR_X - StatsPage.LABEL_X, 2.0)
		canvas.draw_rect(bar, ItemTile.CELL_COLOR)
		canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(progression.xp / progression.needed(), 0.0, 1.0), bar.size.y)), StatIcon.ATTRIBUTE)


## Returns the rows with their places set.
static func laid_out(player: Player) -> Array[CharacterSheet.Row]:
	var rows: Array[CharacterSheet.Row] = CharacterSheet.record_rows(player)
	var y: float = TOP
	for row: CharacterSheet.Row in rows:
		row.top = y
		y += LINE
	return rows


## Returns the row at a point, with the upper left corner of the menu at 0, or null.
static func row_at(player: Player, point: Vector2) -> CharacterSheet.Row:
	for row: CharacterSheet.Row in laid_out(player):
		if Rect2(StatsPage.LEFT, row.top, StatsPage.GEAR_X - StatsPage.LEFT, LINE).has_point(point):
			return row
	return null


## Draws what the character killed, by kind, and what dropped for it, by tier and then consumables, in
## the column that starts [param left] from the left of the menu.
static func draw_tallies(canvas: CanvasItem, player: Player, left: float) -> void:
	var records: Records = player.records
	var x: float = left + StatsPage.LEFT
	var right: float = left + StatsPage.GEAR_X
	PixelFont.draw(canvas, Vector2(x, TOP + 8.0), "Kills", ItemCardView.HEADING)
	var y: float = TOP + 22.0
	var kinds: Array[String] = []
	kinds.assign(records.kills.keys())
	kinds.sort_custom(func(a: String, b: String) -> bool: return records.kills[a] > records.kills[b] or (records.kills[a] == records.kills[b] and a < b))
	if kinds.is_empty():
		PixelFont.draw(canvas, Vector2(x, y), "Nothing yet", ItemCardView.FAINT)
	for kind: String in kinds.slice(0, SHOWN_KINDS):
		PixelFont.draw(canvas, Vector2(x, y), kind, ItemCardView.TEXT)
		PixelFont.draw_right(canvas, Vector2(right, y), str(records.kills[kind]), ItemCardView.TEXT)
		y += TALLY_LINE
	y = TOP + 22.0 + SHOWN_KINDS * TALLY_LINE + 8.0
	PixelFont.draw(canvas, Vector2(x, y), "Drops", ItemCardView.HEADING)
	y += 14.0
	var tiers: Array[ItemQuality] = ItemQuality.all()
	var rows: int = ceili(tiers.size() / 2.0)
	for i: int in tiers.size():
		var quality: ItemQuality = tiers[i]
		var count: int = records.drops.get(quality.rank, 0)
		var at: Vector2 = Vector2(x + floorf(float(i) / rows) * TIER_COLUMN, y + (i % rows) * TALLY_LINE)
		var shade: Color = quality.color if count > 0 else quality.color.darkened(0.55)
		var mark: float = TierMark.draw(canvas, quality, at + Vector2(0.0, -3.0), 7.0, shade)
		# A letter is its own name; a symbol's tier is named beside it.
		if quality.symbol != ItemQuality.Symbol.LETTER:
			PixelFont.draw(canvas, at + Vector2(mark + 3.0, 0.0), quality.label, shade)
		PixelFont.draw_right(canvas, at + Vector2(TIER_COLUMN - 12.0, 0.0), str(count), ItemCardView.TEXT if count > 0 else ItemCardView.FAINT)
	y += rows * TALLY_LINE + 4.0
	PixelFont.draw(canvas, Vector2(x, y), "Consumables", ItemCardView.TEXT)
	PixelFont.draw_right(canvas, Vector2(right, y), str(records.consumables_dropped), ItemCardView.TEXT if records.consumables_dropped > 0 else ItemCardView.FAINT)

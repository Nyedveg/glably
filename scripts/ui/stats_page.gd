class_name StatsPage
extends RefCounted
## Draws the four lists of stats (vitals, defensive, movement, offensive), one at a time, chosen by
## subtabs. Shown in [StatisticsPanel]. Also lays out the rows for their tooltips.

const TOP: float = 28.0
const LINE: float = 11.0
const LEFT: float = 10.0
const LABEL_X: float = 21.0
const VALUE_X: float = 156.0
const EXTRA_X: float = 161.0
const GEAR_X: float = 226.0
## Subtabs, by group of [method CharacterSheet.rows].
const SUBTABS: Dictionary[int, Rect2] = {
	1: Rect2(10.0, TOP, 50.0, 14.0),
	2: Rect2(64.0, TOP, 52.0, 14.0),
	3: Rect2(120.0, TOP, 50.0, 14.0),
	4: Rect2(174.0, TOP, 52.0, 14.0),
}
const LIST_TOP: float = 50.0


## Draws the subtabs and one list, with the upper left corner of the column at 0. [param group] is the
## open subtab.
static func draw(canvas: CanvasItem, player: Player, group: int, mouse: Vector2) -> void:
	for row: CharacterSheet.Row in laid_out(player, group):
		draw_row(canvas, row, row.top)
	for tab: int in SUBTABS:
		var rect: Rect2 = SUBTABS[tab]
		var is_lit: bool = tab == group or rect.has_point(mouse)
		canvas.draw_rect(rect, Color(0.36, 0.40, 0.66) if is_lit else Color(0.22, 0.20, 0.36))
		var color: Color = ItemCardView.TEXT if tab == group else ItemCardView.FAINT
		PixelFont.draw_centered(canvas, rect.position + Vector2(rect.size.x * 0.5, 10.0), CharacterSheet.GROUP_NAMES[tab], color)


## Returns the rows of one group, with their places set.
static func laid_out(player: Player, group: int) -> Array[CharacterSheet.Row]:
	var shown: Array[CharacterSheet.Row] = []
	var y: float = LIST_TOP
	for row: CharacterSheet.Row in CharacterSheet.rows(player):
		if row.kind < 0 and row.group == group:
			row.top = y
			y += LINE
			shown.append(row)
	return shown


## Returns the row at a point, with the upper left corner of the column at 0, or null.
static func row_at(player: Player, point: Vector2, group: int) -> CharacterSheet.Row:
	for row: CharacterSheet.Row in laid_out(player, group):
		if Rect2(LEFT, row.top, GEAR_X - LEFT, LINE).has_point(point):
			return row
	return null


## Returns the subtab at a point, or -1.
static func subtab_at(point: Vector2) -> int:
	for tab: int in SUBTABS:
		if SUBTABS[tab].has_point(point):
			return tab
	return -1


## Bottom of the longest group, for checks.
static func height_of(player: Player) -> float:
	var bottom: float = 0.0
	for group: int in SUBTABS:
		for row: CharacterSheet.Row in laid_out(player, group):
			bottom = maxf(bottom, row.top + LINE)
	return bottom


## One small row: icon, label, value, what goes with it, the part from gear.
static func draw_row(canvas: CanvasItem, row: CharacterSheet.Row, y: float) -> void:
	var baseline: float = y + 8.0
	StatIcon.draw(canvas, row.icon, Vector2(LEFT, y + 1.0))
	PixelFont.draw(canvas, Vector2(LABEL_X, baseline), row.label, ItemCardView.LABEL)
	PixelFont.draw_right(canvas, Vector2(VALUE_X, baseline), row.value, ItemCardView.TEXT)
	PixelFont.draw(canvas, Vector2(EXTRA_X, baseline), row.extra, ItemCardView.FAINT)
	PixelFont.draw_right(canvas, Vector2(GEAR_X, baseline), row.gear, ItemCardView.BETTER)

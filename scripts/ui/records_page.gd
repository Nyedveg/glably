class_name RecordsPage
extends RefCounted
## Draws the Stats page: level and what the character has done.

const TOP: float = 34.0
const LINE: float = 15.0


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
